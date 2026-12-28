# frozen_string_literal: true

# A complaint about a published clinical case. Reasons that concern the
# patient's privacy take the case off the site at once, until a moderator has
# looked: a recognisable patient should not wait in a queue. The others wait
# for the moderator with the case still up.
class CaseReport < ApplicationRecord
  after_create_commit -> { ModerationNoticeJob.perform_later(self, 'queued') }

  PRIVACY_REASONS = %w[identifiable no_consent].freeze

  belongs_to :dentist_case
  belongs_to :reporter, class_name: 'User', optional: true
  belongs_to :resolved_by, class_name: 'User', optional: true

  enum :reason, { identifiable: 'identifiable', no_consent: 'no_consent', not_own_work: 'not_own_work',
                  misleading: 'misleading', other: 'other' }, validate: true
  enum :status, { open: 'open', resolved: 'resolved' }

  validates :comment, length: { maximum: 2000 }
  validates :comment, presence: true, if: :other?

  # Saves the report and, for a privacy reason, hides the case in the same
  # transaction: a report that is recorded but leaves the photo up is the
  # failure this exists to prevent.
  def file!
    transaction do
      save!
      dentist_case.update!(status: :pending, reviewed_at: nil) if privacy? && dentist_case.approved?
    end
  end

  def privacy?
    PRIVACY_REASONS.include?(reason)
  end
end
