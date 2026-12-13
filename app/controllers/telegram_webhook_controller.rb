# frozen_string_literal: true

# Telegram posts the bot's updates here (Auth::Services::TelegramUpdate). The
# secret header proves the sender is Telegram, since the address is public.
class TelegramWebhookController < ActionController::API
  def create
    given = request.headers['X-Telegram-Bot-Api-Secret-Token'].to_s
    unless Auth::Services::TelegramBot.configured? &&
           ActiveSupport::SecurityUtils.secure_compare(given, Auth::Services::TelegramBot.webhook_secret)
      return head :unauthorized
    end

    Auth::Services::TelegramUpdate.new(request.request_parameters.deep_stringify_keys).call
    head :ok
  rescue StandardError => e
    # Answered with 200 anyway: Telegram retries a failed update forever, and
    # one bad update must not block every one after it.
    Rails.error.report(e, handled: true)
    head :ok
  end
end
