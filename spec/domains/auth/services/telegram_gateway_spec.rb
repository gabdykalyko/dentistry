# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Auth::Services::TelegramGateway do
  def gateway(answer)
    calls = []
    http = lambda do |url, headers, body|
      calls << { url:, headers:, body: }
      answer
    end
    [described_class.new(token: 'secret', http:), calls]
  end

  it 'hands Telegram our own code, with its lifetime, and returns the request id' do
    subject, calls = gateway({ 'ok' => true, 'result' => { 'request_id' => 'abc' } })

    expect(subject.deliver(phone: '+77011234567', code: '482913')).to eq('abc')
    expect(calls.sole[:body]).to eq(phone_number: '+77011234567', code: '482913', ttl: 600)
    expect(calls.sole[:headers]['Authorization']).to eq('Bearer secret')
  end

  it 'turns a refusal into a failure that says why' do
    subject, = gateway({ 'ok' => false, 'error' => 'PHONE_NUMBER_NOT_FOUND' })

    expect { subject.deliver(phone: '+77011234567', code: '1') }
      .to raise_error(Auth::Services::CodeDelivery::Failed, 'PHONE_NUMBER_NOT_FOUND')
  end

  it 'treats an answer it cannot read as a failure' do
    subject, = gateway('<html>bad gateway</html>')

    expect { subject.deliver(phone: '+77011234567', code: '1') }
      .to raise_error(Auth::Services::CodeDelivery::Failed, 'unparseable response')
  end
end
