# frozen_string_literal: true

namespace :telegram do
  desc 'Point the bot webhook at https://APP_HOST/telegram/webhook (the entrypoint runs this on every boot)'
  task set_webhook: :environment do
    bot = Auth::Services::TelegramBot
    next puts('[telegram] TELEGRAM_BOT_TOKEN not set, skipping webhook') unless bot.configured?
    next puts('[telegram] APP_HOST not set, skipping webhook') if ENV['APP_HOST'].blank?

    url = "https://#{ENV.fetch('APP_HOST')}/telegram/webhook"
    bot.call('setWebhook', url:, secret_token: bot.webhook_secret, allowed_updates: %w[message callback_query])
    puts "[telegram] webhook set: #{url}"
  rescue Auth::Services::TelegramBot::Failed => e
    puts "[telegram] webhook NOT set: #{e.message}"
  end
end
