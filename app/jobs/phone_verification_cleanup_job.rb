# frozen_string_literal: true

# Deletes one-time-code rows nobody can use any more.
#
# Every row holds a phone number. A code lives ten minutes, a proved phone thirty,
# and the widest rate-limit window looks back an hour (Auth::Services::
# PhoneVerifier), so after a day a row is no use to anything — keeping it would
# only be keeping personal data for its own sake. A day rather than an hour
# leaves room to look into something odd that happened yesterday.
class PhoneVerificationCleanupJob < ApplicationJob
  queue_as :default

  KEEP_FOR = 1.day

  def perform
    PhoneVerification.where(created_at: ...KEEP_FOR.ago).in_batches(of: 1000).delete_all
  end
end
