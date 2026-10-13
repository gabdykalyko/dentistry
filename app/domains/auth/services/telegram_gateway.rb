# frozen_string_literal: true

module Auth
  module Services
    # Delivers a one-time code through Telegram's Gateway API: $0.01 a code, no
    # sender name to register with the operators, no contract. Ported from duel.
    #
    # We hand Telegram our own code rather than letting it make one: the code is
    # already issued, digested and attempt-limited by PhoneVerification, and two
    # systems counting attempts separately could not see each other's counters.
    #
    # It reaches only numbers with a Telegram account, and it sends codes only,
    # never other messages, so appointment notifications still need SMS.
    class TelegramGateway
      ENDPOINT = 'https://gatewayapi.telegram.org/sendVerificationMessage'

      # `http` is the seam tests replace: a callable taking (url, headers, body)
      # and answering a parsed Hash.
      def initialize(token:, ttl: PhoneVerification::CODE_TTL.to_i, http: nil)
        @token = token
        @ttl = ttl
        @http = http || method(:post_json)
      end

      def deliver(phone:, code:)
        body = @http.call(ENDPOINT, { 'Authorization' => "Bearer #{@token}", 'Content-Type' => 'application/json' },
                          { phone_number: phone, code:, ttl: @ttl })

        # The commonest refusal is a number with no Telegram account; the patient
        # typing it has to hear that, not wait for a code that is not coming.
        raise CodeDelivery::Failed, failure_of(body) unless body.is_a?(Hash) && body['ok']

        body.dig('result', 'request_id')
      end

      private

      def failure_of(body)
        body.is_a?(Hash) ? body['error'].presence || 'unknown error' : 'unparseable response'
      end

      # This runs inside the request the patient is waiting on, so the timeouts
      # are short: a slow gateway should cost them an error they can read, not a
      # booking dialog that hangs.
      def post_json(url, headers, payload)
        uri = URI(url)
        request = Net::HTTP::Post.new(uri, headers)
        request.body = payload.to_json

        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
          http.request(request)
        end

        JSON.parse(response.body)
      rescue JSON::ParserError
        { 'ok' => false, 'error' => 'unparseable response' }
      end
    end
  end
end
