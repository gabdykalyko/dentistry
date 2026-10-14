# frozen_string_literal: true

module Auth
  module Services
    # Issues and checks one-time phone codes.
    #
    # Rate limits are counted from the phone_verifications rows themselves
    # rather than from a cache: the test and (partly) development environments
    # run on a :null_store, so a cache-based limiter would silently allow
    # everything, which is the worst possible failure mode for this.
    class PhoneVerifier
      MAX_PER_PHONE = 3
      PER_PHONE_WINDOW = 15.minutes
      MAX_PER_IP = 10
      PER_IP_WINDOW = 1.hour

      Result = Struct.new(:verification, :error_code, keyword_init: true) do
        def success?
          error_code.nil?
        end
      end

      def issue(phone:, request_ip: nil)
        normalized_phone = User.normalize_phone_number(phone)
        return failure('INVALID_PHONE_FORMAT') unless normalized_phone&.match?(/\A\+7\d{10}\z/)
        return failure('TOO_MANY_CODE_REQUESTS') if phone_limit_reached?(normalized_phone)
        return failure('TOO_MANY_CODE_REQUESTS') if ip_limit_reached?(request_ip)

        code = PhoneVerification.generate_code
        verification = PhoneVerification.create!(
          phone: normalized_phone,
          code_digest: PhoneVerification.digest_code(code),
          expires_at: PhoneVerification::CODE_TTL.from_now,
          request_ip: request_ip
        )
        deliver(verification, code) || Result.new(verification: verification)
      end

      def verify(phone:, code:)
        verification = PhoneVerification.for_phone(phone).pending.recent_first.first
        return failure('VERIFICATION_NOT_FOUND') if verification.nil?
        return failure('TOO_MANY_ATTEMPTS') unless verification.attempts_left?

        verification.update!(attempts: verification.attempts + 1)
        return failure('INVALID_CODE') unless verification.code_matches?(code)

        verification.update!(verified_at: Time.current)
        Result.new(verification: verification)
      end

      # Consumes the proof that this phone was verified recently and returns the
      # record, or nil when there is nothing to consume so the caller can reject
      # the request.
      def consume_verified(phone:)
        verification = PhoneVerification.for_phone(phone).usable.recent_first.first
        return nil if verification.nil?

        verification.update!(consumed_at: Time.current)
        verification
      end

      def verified?(phone:)
        PhoneVerification.for_phone(phone).usable.exists?
      end

      private

      # A code that did not go out is taken back: the per-phone limit exists to
      # stop somebody spending our money, not to lock out a person whose code
      # never arrived. Returns a failure, or nil when the code is on its way.
      def deliver(verification, code)
        CodeDelivery.deliver(phone: verification.phone, code:)
        AnalyticsEvent.track(:code_sent, channel: CodeDelivery.channel)
        nil
      rescue CodeDelivery::Failed => e
        Rails.logger.warn("[code] delivery to #{verification.phone.last(4).rjust(12, '*')} failed: #{e.message}")
        verification.destroy!
        failure('CODE_DELIVERY_FAILED')
      end

      def phone_limit_reached?(phone)
        PhoneVerification.for_phone(phone).issued_since(PER_PHONE_WINDOW.ago).count >= MAX_PER_PHONE
      end

      def ip_limit_reached?(request_ip)
        return false if request_ip.blank?

        PhoneVerification.from_ip(request_ip).issued_since(PER_IP_WINDOW.ago).count >= MAX_PER_IP
      end

      def failure(code)
        Result.new(error_code: code)
      end
    end
  end
end
