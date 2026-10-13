# frozen_string_literal: true

module Auth
  module Services
    # Gets a one-time code to the phone, over whichever channel this deployment
    # has.
    #
    # - Telegram, when TELEGRAM_GATEWAY_TOKEN is set. Sent within the request,
    #   because only the gateway's answer says whether the number has Telegram,
    #   and a patient whose code is not coming must be told so now.
    # - SMS otherwise, through SmsDeliveryJob, off the request as before. In
    #   development and test that writes the code to the log.
    #
    # Once an SMS provider exists it becomes the fallback for numbers without
    # Telegram; until then those numbers get CODE_DELIVERY_FAILED.
    module CodeDelivery
      # One name for every way a send fails: a refusal, a timeout, a connection
      # nobody answered. To the patient they are the same.
      class Failed < StandardError; end

      module_function

      def deliver(phone:, code:)
        return SmsDeliveryJob.perform_later(phone:, text: sms_text(code)) unless telegram

        telegram.deliver(phone:, code:)
      rescue Failed
        raise
      rescue StandardError => e
        raise Failed, "#{e.class}: #{e.message}"
      end

      # What the interface promises: "the code will come in Telegram" or "by SMS".
      def channel
        telegram ? 'telegram' : 'sms'
      end

      def telegram
        return @telegram if defined?(@telegram)

        token = ENV['TELEGRAM_GATEWAY_TOKEN'].presence
        @telegram = token && TelegramGateway.new(token:)
      end

      # Tests swap the gateway in and out.
      def telegram=(gateway)
        @telegram = gateway
      end

      def reset!
        remove_instance_variable(:@telegram) if defined?(@telegram)
      end

      def sms_text(code)
        I18n.t('auth.code_sms', code:, locale: :ru)
      end
    end
  end
end
