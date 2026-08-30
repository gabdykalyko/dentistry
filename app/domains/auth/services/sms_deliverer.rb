# frozen_string_literal: true

module Auth
  module Services
    # Sends short messages to a phone number.
    #
    # There is no SMS provider wired up yet. In development and test the message
    # goes to the log so the whole flow is usable end to end; in production this
    # raises on purpose, so the app cannot be deployed while quietly failing to
    # deliver codes. Plug a provider (Mobizon, SMSC, Twilio) in here.
    #
    # This is called from SmsDeliveryJob, never from a request, so a provider
    # that blocks for ten seconds costs a background thread rather than a
    # patient's booking. Anything raised here is retried by the job.
    module SmsDeliverer
      class NoProviderConfigured < StandardError; end

      module_function

      def deliver(phone:, text:)
        raise NoProviderConfigured, no_provider_message if Rails.env.production?

        Rails.logger.info("[sms] #{phone}: #{text}")
        nil
      end

      def no_provider_message
        'No SMS provider is configured. Implement Auth::Services::SmsDeliverer#deliver ' \
          'before running phone verification in production.'
      end
    end
  end
end
