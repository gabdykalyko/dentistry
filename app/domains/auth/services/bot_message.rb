# frozen_string_literal: true

module Auth
  module Services
    # One message from the bot to one person, in the language they use the site
    # in (User#locale). The block writes the text for that locale; it is HTML,
    # so whatever a person typed is escaped by the block. Somebody without a
    # Telegram on their account simply gets nothing.
    module BotMessage
      def self.deliver(user)
        return if user&.telegram_id.blank?

        TelegramMessageJob.perform_later(chat_id: user.telegram_id, text: yield(user.message_locale))
      end

      # An address on the site, in that language, for a message.
      def self.site_url(path = '', locale: :ru)
        host = ENV['APP_HOST'].presence || 'localhost:3000'
        "https://#{host}#{'/kk' if locale.to_s == 'kk'}#{path}"
      end
    end
  end
end
