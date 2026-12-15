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
  # Open inboxes and visit pages on the site refresh themselves (Turbo Streams
  # over Action Cable): a new request shows up at the clinic without a reload.
  after_commit :refresh_open_pages, on: %i[create update]

  validates :requested_at, presence: true
  validates :guest_phone, format: { with: /\A\+7\d{10}\z/, message: :invalid_phone_format }, allow_blank: true
  validate :patient_identity_present
  validate :dentist_works_in_clinic
  validate :requested_at_is_available, on: :create
  validate :branch_belongs_to_clinic

  scope :recent_first, -> { order(requested_at: :desc, created_at: :desc) }
  scope :created_since, ->(time) { where(created_at: time..) }

  # The inbox of whoever is signed in: their own requests as a dentist, and
  # every request at the clinics they manage. The app and the site both read it.
  def self.incoming_for(user)
    by_clinic = where(clinic_id: user.managed_clinics.select(:id))
    user.dentist_profile ? by_clinic.or(where(dentist_profile_id: user.dentist_profile.id)) : by_clinic
  end
  # One account can still hammer a clinic's inbox. Generous for a real patient.
  PATIENT_REQUESTS_PER_WINDOW = 10
  REQUEST_WINDOW = 1.hour

  # Who asked: the account's name, or the name a guest typed before the beta.
  def patient_name
    return guest_name if guest_name.present?

    [patient&.first_name, patient&.last_name].compact.join(' ').presence
  end

  # Only on requests from before the Telegram-only beta.
  def patient_phone
    guest_phone.presence || patient&.phone
  end

  def self.patient_limit_reached?(patient)
    return false if patient.blank?

    where(patient: patient).created_since(REQUEST_WINDOW.ago).count >= PATIENT_REQUESTS_PER_WINDOW
  end

  private

  # A refresh carries no data: each open page asks the server again, with its
  # own session, so nothing private travels through the stream.
  def refresh_open_pages
    streams = [[dentist_profile, :requests], [clinic, :requests]]
    streams << [patient, :visits] if patient
    # The request id lets the page that made the change skip its own echo.
    streams.each { |stream| Turbo::StreamsChannel.broadcast_refresh_to(*stream, request_id: Turbo.current_request_id) }
  end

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
