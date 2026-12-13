# frozen_string_literal: true

# Sign-in attempts are dead after ten minutes and invites after a week; the rows
# only say who pressed what and when, so they go a day after expiring.
class TelegramLoginCleanupJob < ApplicationJob
  queue_as :default

  def perform
    TelegramLogin.where(expires_at: ...1.day.ago).delete_all
  end
end
