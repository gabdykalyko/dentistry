# frozen_string_literal: true

# For what waits for a moderator (a clinic, a dentist's profile, a case):
# tells the moderators it has arrived and its author what was decided.
module ModerationNotices
  extend ActiveSupport::Concern

  included do
    after_create_commit -> { ModerationNoticeJob.perform_later(self, 'queued') }, if: :pending?
    after_update_commit -> { ModerationNoticeJob.perform_later(self, 'decided') },
                        if: -> { saved_change_to_status? && !pending? }
    # Sent in again after a refusal.
    after_update_commit -> { ModerationNoticeJob.perform_later(self, 'queued') },
                        if: -> { pending? && saved_change_to_status?(from: 'rejected') }
  end
end
