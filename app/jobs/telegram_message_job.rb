# frozen_string_literal: true

# One message through the Telegram bot (appointment notifications). Off the
# request, and retried: a clinic that never hears about a patient is the failure
# the product exists to avoid. The text is HTML, already escaped by its author.
class TelegramMessageJob < ApplicationJob
  queue_as :default
  # The text names people, and an enqueued job writes its arguments to the log.
  self.log_arguments = false

  retry_on Auth::Services::TelegramBot::Failed, wait: :polynomially_longer, attempts: 5

  def perform(chat_id:, text:)
    return unless Auth::Services::TelegramBot.configured?

    Auth::Services::TelegramBot.send_message(chat_id:, text:)
  end
end
