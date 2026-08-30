# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GraphQL phone code login', type: :request do
  let(:phone) { '+77015550033' }

  let(:login_mutation) do
    <<~GRAPHQL
      mutation LoginWithPhoneCode($input: LoginWithPhoneCodeInput!) {
        loginWithPhoneCode(input: $input) {
          user { id firstName }
          token
          errors { code field }
        }
      }
    GRAPHQL
  end
  # The account a patient gets from booking: no password they have ever seen.
  let!(:patient) { User.find_or_create_patient_by_phone!(phone:, name: 'Айгуль') }

  def request_code(for_phone: phone, code: '123456')
    allow(PhoneVerification).to receive(:generate_code).and_return(code)
    graphql_request(
      query: <<~GRAPHQL,
        mutation RequestPhoneVerification($input: RequestPhoneVerificationInput!) {
          requestPhoneVerification(input: $input) { success errors { code } }
        }
      GRAPHQL
      variables: { input: { phone: for_phone } }
    )
  end

  def sign_in_with(code:, for_phone: phone)
    graphql_request(query: login_mutation, variables: { input: { phone: for_phone, code: } })
  end

  it 'lets a patient in with a code, without a password they never set' do
    request_code

    result = sign_in_with(code: '123456')

    expect(result.dig('data', 'loginWithPhoneCode', 'errors')).to eq([])
    expect(result.dig('data', 'loginWithPhoneCode', 'user', 'firstName')).to eq('Айгуль')
    expect(result.dig('data', 'loginWithPhoneCode', 'token')).to be_present
  end

  it 'opens the account for the rest of the session' do
    request_code
    sign_in_with(code: '123456')

    result = graphql_request(query: '{ currentUser { firstName } }')

    expect(result.dig('data', 'currentUser', 'firstName')).to eq('Айгуль')
  end

  it 'refuses a wrong code' do
    request_code

    result = sign_in_with(code: '000000')

    expect(result.dig('data', 'loginWithPhoneCode', 'errors')).to eq([{ 'code' => 'INVALID_CODE', 'field' => 'code' }])
    expect(result.dig('data', 'loginWithPhoneCode', 'user')).to be_nil
  end

  it 'refuses a code that was never issued' do
    result = sign_in_with(code: '123456')

    expect(result.dig('data', 'loginWithPhoneCode', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
  end

  it 'burns the code, so the same one cannot be replayed' do
    request_code
    sign_in_with(code: '123456')

    second = sign_in_with(code: '123456')

    expect(second.dig('data', 'loginWithPhoneCode', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
  end

  # Proving a phone says who is holding it, not that they should have an
  # account. Only booking creates one.
  it 'does not create an account for a phone nobody registered' do
    request_code(for_phone: '+77015550099')

    result = sign_in_with(code: '123456', for_phone: '+77015550099')

    expect(result.dig('data', 'loginWithPhoneCode', 'errors')).to eq([{ 'code' => 'USER_NOT_FOUND', 'field' => 'phone' }])
    expect(User.count).to eq(1)
  end

  it 'cannot spend one code on both a login and a booking' do
    request_code
    sign_in_with(code: '123456')

    expect(Auth::Services::PhoneVerifier.new.verified?(phone:)).to be(false)
  end
end
