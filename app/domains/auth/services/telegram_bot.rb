# frozen_string_literal: true

module Auth
  module Services
    # The Bot API, as much of it as the app uses: the bot signs people in
    # (TelegramUpdate) and carries appointment notifications (Notifier).
    #
    # TELEGRAM_BOT_TOKEN turns it on. Without it nothing is sent and sign-in is
    # unavailable, which is what development and test want.
    module TelegramBot
      API = 'https://api.telegram.org'

      class Failed < StandardError; end

      module_function

      def configured?
        token.present?
      end

      def token
        ENV.fetch('TELEGRAM_BOT_TOKEN', nil)
      end

      # The bot's @username for t.me links, asked once per process.
      def username
        return nil unless configured?

        @username ||= call('getMe').dig('result', 'username')
      rescue Failed
        nil
      end

      # Telegram echoes this in a header on every webhook call, so only Telegram
      # can post updates. Derived from secret_key_base: nothing extra to manage.
      def webhook_secret
        OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, 'telegram-webhook')
      end

      def send_message(chat_id:, text:, **)
        call('sendMessage', chat_id:, text:, parse_mode: 'HTML', link_preview_options: { is_disabled: true }, **)
      end

      # Raises Failed when Telegram says no, so a job can retry. Never puts the
      # token (it is in the URL) into a log or an error.
      def call(method, params = {})
        raise Failed, 'TELEGRAM_BOT_TOKEN is not set' unless configured?

        uri = URI("#{API}/bot#{token}/#{method}")
        request = Net::HTTP::Post.new(uri, 'Content-Type' => 'application/json')
        request.body = params.to_json
        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
          http.request(request)
        end
        body = JSON.parse(response.body)
        raise Failed, "#{method}: #{body['description']}" unless body['ok']

        body
      rescue JSON::ParserError, SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError => e
        raise Failed, "#{method}: #{e.class}"
      end
    end
  end
end
