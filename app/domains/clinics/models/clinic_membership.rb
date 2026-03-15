# frozen_string_literal: true

class ClinicMembership < ApplicationRecord
  belongs_to :clinic
  belongs_to :dentist_profile
  belongs_to :clinic_branch, optional: true

  enum :status, {
    pending_clinic: 'pending_clinic',
    pending_dentist: 'pending_dentist',
    active: 'active',
    rejected: 'rejected'
  }

  validates :dentist_profile_id, uniqueness: { scope: :clinic_id }

  scope :active, -> { where(status: :active) }

  def confirm_by_clinic!
    update!(confirmed_by_clinic_at: Time.current)
    activate_if_both_confirmed!
  end

  def confirm_by_dentist!
    update!(confirmed_by_dentist_at: Time.current)
    activate_if_both_confirmed!
  end

  private

  def activate_if_both_confirmed!
    return unless confirmed_by_clinic_at? && confirmed_by_dentist_at?

    update!(status: :active)
  end
end
