# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GraphQL phone verifications', type: :request do
  let(:request_mutation) do
    <<~GRAPHQL
      mutation RequestPhoneVerification($input: RequestPhoneVerificationInput!) {
        requestPhoneVerification(input: $input) {
          success
          errors { code field }
        }
      }
    GRAPHQL
  end

  let(:confirm_mutation) do
    <<~GRAPHQL
      mutation ConfirmPhoneVerification($input: ConfirmPhoneVerificationInput!) {
        confirmPhoneVerification(input: $input) {
          verified
          errors { code field }
        }
      }
    GRAPHQL
  end

  def request_code(phone)
    graphql_request(query: request_mutation, variables: { input: { phone: } })
  end

  def confirm_code(phone, code)
    graphql_request(query: confirm_mutation, variables: { input: { phone:, code: } })
  end

  it 'issues a code and stores it hashed, never in the clear' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')

    result = request_code('+7 (701) 555-00-11')

    expect(result.dig('data', 'requestPhoneVerification', 'success')).to be(true)
    verification = PhoneVerification.sole
    expect(verification.phone).to eq('+77015550011')
    expect(verification.code_digest).not_to include('123456')
    expect(verification.code_matches?('123456')).to be(true)
  end

  it 'rejects a phone that is not a Kazakh mobile number' do
    result = request_code('12345')

    expect(result.dig('data', 'requestPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'INVALID_PHONE_FORMAT', 'field' => 'phone' }]
    )
    expect(PhoneVerification.count).to be_zero
  end

  it 'confirms the right code' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    request_code('+77015550011')

    result = confirm_code('+77015550011', '123456')

    expect(result.dig('data', 'confirmPhoneVerification', 'verified')).to be(true)
    expect(PhoneVerification.sole.verified_at).to be_present
  end

  it 'rejects a wrong code and counts the attempt' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    request_code('+77015550011')

    result = confirm_code('+77015550011', '000000')

    expect(result.dig('data', 'confirmPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'INVALID_CODE', 'field' => 'code' }]
    )
    expect(PhoneVerification.sole.attempts).to eq(1)
    expect(PhoneVerification.sole.verified_at).to be_nil
  end

  it 'stops accepting attempts after five wrong codes' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    request_code('+77015550011')

    PhoneVerification::MAX_ATTEMPTS.times { confirm_code('+77015550011', '000000') }
    result = confirm_code('+77015550011', '123456')

    expect(result.dig('data', 'confirmPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'TOO_MANY_ATTEMPTS', 'field' => 'code' }]
    )
    expect(PhoneVerification.sole.verified_at).to be_nil
  end

  it 'ignores an expired code' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    request_code('+77015550011')
    PhoneVerification.sole.update!(expires_at: 1.minute.ago)

    result = confirm_code('+77015550011', '123456')

    expect(result.dig('data', 'confirmPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'VERIFICATION_NOT_FOUND', 'field' => 'code' }]
    )
  end

  it 'limits how many codes one phone can ask for' do
    Auth::Services::PhoneVerifier::MAX_PER_PHONE.times { request_code('+77015550011') }

    result = request_code('+77015550011')

    expect(result.dig('data', 'requestPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'TOO_MANY_CODE_REQUESTS', 'field' => 'phone' }]
    )
    expect(PhoneVerification.count).to eq(Auth::Services::PhoneVerifier::MAX_PER_PHONE)
  end

  it 'limits how many codes one IP can ask for across different phones' do
    limit = Auth::Services::PhoneVerifier::MAX_PER_IP
    limit.times { |index| request_code(format('+7701555%04d', index)) }

    result = request_code('+77019999999')

    expect(result.dig('data', 'requestPhoneVerification', 'errors')).to eq(
      [{ 'code' => 'TOO_MANY_CODE_REQUESTS', 'field' => 'phone' }]
    )
    expect(PhoneVerification.count).to eq(limit)
  end

  it 'lets the phone be verified again once the window has passed' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    Auth::Services::PhoneVerifier::MAX_PER_PHONE.times { request_code('+77015550011') }
    PhoneVerification.update_all(created_at: 1.hour.ago) # rubocop:disable Rails/SkipsModelValidations

    result = request_code('+77015550011')

    expect(result.dig('data', 'requestPhoneVerification', 'errors')).to eq([])
  end

  it 'hands the message to a job rather than sending it inside the request' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    request_code('+7 (701) 555-00-11')

    expect(Auth::Services::SmsDeliverer).not_to have_received(:deliver)
    expect(SmsDeliveryJob).to have_been_enqueued.with(phone: '+77015550011', text: 'Код подтверждения Dentistry: 123456')
  end

  it 'still issues the code when the provider is down: delivery is not the request\'s problem' do
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    allow(Auth::Services::SmsDeliverer).to receive(:deliver).and_raise(StandardError, 'provider is on fire')

    result = request_code('+77015550011')

    expect(result.dig('data', 'requestPhoneVerification', 'success')).to be(true)
    expect(PhoneVerification.last.code_matches?('123456')).to be(true)
  end

  it 'does not send anything in production without a provider' do
    allow(Rails.env).to receive(:production?).and_return(true)

    expect { Auth::Services::SmsDeliverer.deliver(phone: '+77015550011', text: 'x') }
      .to raise_error(Auth::Services::SmsDeliverer::NoProviderConfigured)
  end
end
