# frozen_string_literal: true

# A complaint about a published review. Unlike a case report, no reason hides
# the review at once: reviews are what a dentist would most like to see gone,
# so one click from anyone must not take a bad review down. A moderator reads
# the report and rejects the review in the panel if it breaks the rules.
class ReviewReport < ApplicationRecord
  after_create_commit -> { ModerationNoticeJob.perform_later(self, 'queued') }

  belongs_to :review
  belongs_to :reporter, class_name: 'User', optional: true
  belongs_to :resolved_by, class_name: 'User', optional: true

  enum :reason, { personal_data: 'personal_data', offensive: 'offensive', not_a_visit: 'not_a_visit',
                  spam: 'spam', other: 'other' }, validate: true
  enum :status, { open: 'open', resolved: 'resolved' }

  validates :comment, length: { maximum: 2000 }
  validates :comment, presence: true, if: :other?

  # Files a report, or answers with the one this person already has open on
  # this review: pressing twice is not two complaints.
  def self.file(review:, reporter:, reason:, comment:)
    existing = reporter && open.find_by(review:, reporter:)
    existing || create(review:, reporter:, reason:, comment: comment.to_s.strip.presence)
  end
end
