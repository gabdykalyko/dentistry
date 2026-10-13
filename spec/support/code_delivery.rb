# frozen_string_literal: true

# The channel is chosen once from the environment and remembered; examples that
# swap in a gateway must not leak it into the next one.
module CodeDeliveryHelpers
  # Stands in for Telegram's Gateway: records what it was asked to send, or
  # refuses the way the gateway refuses a number with no Telegram account.
  class FakeTelegram
    attr_reader :sent

    def initialize(refuse: nil)
      @refuse = refuse
      @sent = []
    end

    def deliver(phone:, code:)
      raise Auth::Services::CodeDelivery::Failed, @refuse if @refuse

      @sent << { phone:, code: }
      'request-1'
    end
  end

  def use_telegram(refuse: nil)
    FakeTelegram.new(refuse:).tap { |gateway| Auth::Services::CodeDelivery.telegram = gateway }
  end
end

RSpec.configure do |config|
  config.include CodeDeliveryHelpers
  config.after { Auth::Services::CodeDelivery.reset! }
end
