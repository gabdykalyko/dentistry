# frozen_string_literal: true

class Appointment < ApplicationRecord
  belongs_to :patient, class_name: 'User', inverse_of: :appointments, optional: true
  belongs_to :dentist_profile
  belongs_to :clinic
  belongs_to :clinic_branch, optional: true

  has_one :review, dependent: :destroy

  enum :status, {
    pending: 'pending',
    confirmed: 'confirmed',
    rejected: 'rejected',
    cancelled: 'cancelled',
    completed: 'completed'
  }

  before_validation :normalize_guest_phone

  # After commit, not after save: the message must describe a row that really
  # exists, and a rolled-back booking must not text anybody.
  after_create_commit :notify_clinic_of_request
  after_update_commit :notify_patient_of_answer, if: :saved_change_to_status?

  validates :requested_at, presence: true
  validates :guest_phone, format: { with: /\A\+7\d{10}\z/, message: :invalid_phone_format }, allow_blank: true
  validate :patient_identity_present
  validate :dentist_works_in_clinic
  validate :requested_at_is_available, on: :create
  validate :branch_belongs_to_clinic

  scope :recent_first, -> { order(requested_at: :desc, created_at: :desc) }
  scope :created_since, ->(time) { where(created_at: time..) }
  scope :from_guest_phone, ->(phone) { where(guest_phone: User.normalize_phone_number(phone)) }
  # Everything booked from one phone number, whichever side of the patient/guest
  # split it landed on. Booking creates a patient now, so a request made today
  # sits in patient_id while last month's sits in guest_phone.
  scope :for_phone, lambda { |phone|
    normalized = User.normalize_phone_number(phone)

    where(guest_phone: normalized).or(where(patient_id: User.where(phone: normalized).select(:id)))
  }

  # A verified phone stops throwaway numbers, but one number can still hammer a
  # clinic's inbox. These caps are deliberately generous for a real patient.
  GUEST_REQUESTS_PER_WINDOW = 3
  PATIENT_REQUESTS_PER_WINDOW = 10
  REQUEST_WINDOW = 1.hour

  def self.guest_limit_reached?(phone)
    return false if phone.blank?

    from_guest_phone(phone).created_since(REQUEST_WINDOW.ago).count >= GUEST_REQUESTS_PER_WINDOW
  end

  # The cap that applies to somebody who proved a phone but did not sign in.
  # Keyed on the number rather than the account, so creating a patient from a
  # booking cannot be used to trade the guest's three an hour for a patient's
  # ten.
  def self.phone_limit_reached?(phone)
    return false if phone.blank?

    for_phone(phone).created_since(REQUEST_WINDOW.ago).count >= GUEST_REQUESTS_PER_WINDOW
  end

  def self.patient_limit_reached?(patient)
    return false if patient.blank?

    where(patient: patient).created_since(REQUEST_WINDOW.ago).count >= PATIENT_REQUESTS_PER_WINDOW
  end

  private

  def notify_clinic_of_request
    AppointmentNotificationJob.perform_later(appointment_id: id, audience: 'clinic')
  end

  def notify_patient_of_answer
    AppointmentNotificationJob.perform_later(appointment_id: id, audience: 'patient')
  end

  def patient_identity_present
    return if patient.present?
    return if guest_name.present? && guest_phone.present?

    errors.add(:guest_name, :blank) if guest_name.blank?
    errors.add(:guest_phone, :blank) if guest_phone.blank?
  end

  # Only when the dentist actually has a schedule at this clinic. Without one
  # the product still works the old way — a request for any time — so clinics we
  # have not onboarded properly do not become unbookable.
  def requested_at_is_available
    return if dentist_profile_id.blank? || clinic_id.blank? || requested_at.blank?

    membership = dentist_profile.clinic_memberships.active.find_by(clinic_id:)
    return if membership.nil?

    finder = ::Appointments::Services::SlotFinder.new(membership)
    return unless finder.schedule?
    return if finder.available?(requested_at)

    errors.add(:requested_at, :invalid)
  end

  def dentist_works_in_clinic
    return if dentist_profile_id.blank? || clinic_id.blank?
    return if dentist_profile.clinic_memberships.active.exists?(clinic_id:)

    errors.add(:clinic_id, :invalid)
  end

  def branch_belongs_to_clinic
    return if clinic_branch_id.blank? || clinic_id.blank?
    return if clinic_branch&.clinic_id == clinic_id

    errors.add(:clinic_branch_id, :invalid)
  end

  def normalize_guest_phone
    self.guest_phone = User.normalize_phone_number(guest_phone) if guest_phone.present?
  end
end
