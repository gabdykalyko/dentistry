# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SmsDeliveryJob do
  it 'hands the message to the deliverer when it runs' do
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    perform_enqueued_jobs { described_class.perform_later(phone: '+77015550011', text: 'Код подтверждения: 123456') }

    expect(Auth::Services::SmsDeliverer)
      .to have_received(:deliver).with(phone: '+77015550011', text: 'Код подтверждения: 123456')
  end

  # The arguments survive a round trip through the queue. Keyword arguments are
  # the easy thing to get wrong here: a job that enqueues fine and then cannot
  # deserialise itself fails in production and nowhere else.
  it 'round-trips its arguments through serialization' do
    job = described_class.new(phone: '+77015550011', text: 'привет')

    restored = ActiveJob::Base.deserialize(job.serialize)
    restored.send(:deserialize_arguments_if_needed)

    expect(restored.arguments).to eq([{ phone: '+77015550011', text: 'привет' }])
  end

  it 'gives up after three attempts rather than delivering a code that has expired' do
    allow(Auth::Services::SmsDeliverer).to receive(:deliver).and_raise(StandardError, 'timeout')

    # The test adapter re-raises the job's final failure wrapped in a minitest
    # error; what this example is about is how many times it tried first.
    suppress(Minitest::Assertion) do
      perform_enqueued_jobs { described_class.perform_later(phone: '+77015550011', text: 'x') }
    end

    expect(Auth::Services::SmsDeliverer).to have_received(:deliver).exactly(3).times
  end
end
