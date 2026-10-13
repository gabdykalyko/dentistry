# frozen_string_literal: true

require 'rails_helper'

# A code goes out over Telegram when the gateway is configured, inside the
# request so a refusal reaches the patient; otherwise by SMS from a job.
RSpec.describe Auth::Services::PhoneVerifier do
  include ActiveJob::TestHelper

  let(:phone) { '+77011234567' }

  it 'sends the code through Telegram, not the SMS job, when the gateway is set' do
    telegram = use_telegram
    allow(PhoneVerification).to receive(:generate_code).and_return('482913')

    result = described_class.new.issue(phone:)

    expect(result).to be_success
    expect(telegram.sent).to eq([{ phone:, code: '482913' }])
    expect(enqueued_jobs).to be_empty
  end

  it 'takes the code back and says so when Telegram cannot reach the number' do
    use_telegram(refuse: 'PHONE_NUMBER_NOT_FOUND')

    result = described_class.new.issue(phone:)

    expect(result.error_code).to eq('CODE_DELIVERY_FAILED')
    expect(PhoneVerification.for_phone(phone)).to be_empty
  end

  it 'does not spend the per-phone allowance on codes that never went out' do
    use_telegram(refuse: 'PHONE_NUMBER_NOT_FOUND')
    described_class::MAX_PER_PHONE.times { described_class.new.issue(phone:) }

    use_telegram

    expect(described_class.new.issue(phone:)).to be_success
  end

  it 'falls back to the SMS job when there is no gateway' do
    expect { described_class.new.issue(phone:) }.to have_enqueued_job(SmsDeliveryJob)
  end
end
