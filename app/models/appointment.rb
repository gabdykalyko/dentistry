# frozen_string_literal: true

class Appointment < ApplicationRecord
  belongs_to :patient, class_name: 'User', inverse_of: :appointments
  belongs_to :dentist_profile
  belongs_to :clinic
  belongs_to :clinic_branch, optional: true

  enum :status, {
    pending: 'pending',
    confirmed: 'confirmed',
    rejected: 'rejected',
    cancelled: 'cancelled',
    completed: 'completed'
  }

  validates :requested_at, presence: true
  validate :dentist_works_in_clinic
  validate :branch_belongs_to_clinic

  scope :recent_first, -> { order(requested_at: :desc, created_at: :desc) }

  private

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
end
