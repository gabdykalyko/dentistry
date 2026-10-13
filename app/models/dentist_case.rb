# frozen_string_literal: true

# A clinical case: photos of one patient's treatment, by stage and view, shown
# on the dentist's profile and on the page of the procedure it belongs to.
# Patient photos are medical personal data, so the dentist must confirm the
# patient's written consent. A new dentist's first cases go through moderation
# before anyone sees them.
class DentistCase < ApplicationRecord
  # After this many approved cases, and no rejection in the last REJECTION_MEMORY,
  # a dentist has shown they follow the rules and new cases publish straight
  # away. Moderation can still take any case down.
  TRUSTED_AFTER = 3
  REJECTION_MEMORY = 90.days
  MAX_PHOTOS = 12

  belongs_to :dentist_profile
  belongs_to :service, optional: true
  belongs_to :reviewed_by, class_name: 'User', optional: true
  has_many :photos, -> { in_display_order }, class_name: 'CasePhoto', inverse_of: :dentist_case, dependent: :destroy

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :title, presence: true
  validates :visits_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :price_from, :price_to, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  # What a dentist's own submission must carry. Staff creating a case in Avo,
  # and the cases from before photos existed, are not held to it.
  with_options on: :submission do
    validates :consent_confirmed_at, presence: { message: :consent_required }
    validate :before_and_after_present
    validates :photos, length: { maximum: MAX_PHOTOS }
  end

  scope :approved, -> { where(status: :approved) }

  def self.initial_status_for(dentist_profile)
    cases = dentist_profile.dentist_cases
    trusted = cases.approved.count >= TRUSTED_AFTER &&
              !cases.rejected.exists?(reviewed_at: REJECTION_MEMORY.ago..)

    trusted ? :approved : :pending
  end

  def procedure_name
    service&.name || procedure_type
  end

  private

  def before_and_after_present
    stages = photos.map(&:stage)
    return if stages.include?('before') && stages.include?('after')

    errors.add(:base, :before_and_after)
  end
end
