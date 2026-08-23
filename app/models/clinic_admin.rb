# frozen_string_literal: true

class ClinicAdmin < ApplicationRecord
  belongs_to :clinic
  belongs_to :user
  belongs_to :invited_by, class_name: 'User', optional: true

  enum :status, { pending: 'pending', active: 'active' }

  validates :user_id, uniqueness: { scope: :clinic_id }

  scope :active, -> { where(status: :active) }
  scope :pending, -> { where(status: :pending) }

  def accept!
    update!(status: :active, accepted_at: Time.current)
  end
end
