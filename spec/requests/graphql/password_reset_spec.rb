# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GraphQL password reset', type: :request do
  let(:phone) { '+77015550022' }

  let(:reset_mutation) do
    <<~GRAPHQL
      mutation ResetPassword($input: ResetPasswordInput!) {
        resetPassword(input: $input) {
          user { id }
          token
          errors { code field }
        }
      }
    GRAPHQL
  end

  let!(:user) do
    User.create!(
      phone:,
      email: 'reset@example.com',
      password: 'password123',
      password_confirmation: 'password123',
      first_name: 'Айгуль'
    )
  end

  def request_code(for_phone: phone, code: '123456')
    allow(PhoneVerification).to receive(:generate_code).and_return(code)
    graphql_request(
      query: <<~GRAPHQL,
        mutation RequestPhoneVerification($input: RequestPhoneVerificationInput!) {
          requestPhoneVerification(input: $input) { success errors { code field } }
        }
      GRAPHQL
      variables: { input: { phone: for_phone } }
    )
  end

  def reset(code:, password: 'newpassword456', confirmation: nil, for_phone: phone)
    graphql_request(
      query: reset_mutation,
      variables: {
        input: {
          phone: for_phone,
          code:,
          password:,
          passwordConfirmation: confirmation || password
        }
      }
    )
  end

  it 'changes the password when the code from the text is right' do
    request_code

    result = reset(code: '123456')

    expect(result.dig('data', 'resetPassword', 'errors')).to eq([])
    expect(result.dig('data', 'resetPassword', 'user', 'id')).to be_present
    expect(user.reload.valid_password?('newpassword456')).to be(true)
    expect(user.valid_password?('password123')).to be(false)
  end

  it 'signs the person in, so they do not have to type the new password immediately' do
    request_code

    result = reset(code: '123456')

    expect(result.dig('data', 'resetPassword', 'token')).to be_present
  end

  it 'burns the code: the same one cannot reset the password twice' do
    request_code
    reset(code: '123456')

    second = reset(code: '123456', password: 'thirdpassword789')

    expect(second.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
    expect(user.reload.valid_password?('newpassword456')).to be(true)
  end

  it 'refuses a wrong code and leaves the password alone' do
    request_code

    result = reset(code: '000000')

    expect(result.dig('data', 'resetPassword', 'errors')).to eq([{ 'code' => 'INVALID_CODE', 'field' => 'code' }])
    expect(user.reload.valid_password?('password123')).to be(true)
  end

  it 'refuses a code that was never issued' do
    result = reset(code: '123456')

    expect(result.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
    expect(user.reload.valid_password?('password123')).to be(true)
  end

  it 'refuses an expired code' do
    request_code
    PhoneVerification.update_all(expires_at: 1.minute.ago) # rubocop:disable Rails/SkipsModelValidations

    result = reset(code: '123456')

    expect(result.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
    expect(user.reload.valid_password?('password123')).to be(true)
  end

  # A verified phone with no account behind it must not become an account.
  it 'does not create anything for a phone nobody registered' do
    request_code(for_phone: '+77015550099')

    result = reset(code: '123456', for_phone: '+77015550099')

    expect(result.dig('data', 'resetPassword', 'errors')).to eq([{ 'code' => 'USER_NOT_FOUND', 'field' => 'phone' }])
    expect(User.count).to eq(1)
  end

  it 'keeps the code alive when the new password is rejected, so a typo costs no second text' do
    request_code

    rejected = reset(code: '123456', password: 'short')

    expect(rejected.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['PASSWORD_TOO_SHORT'])

    retried = reset(code: '123456', password: 'newpassword456')

    expect(retried.dig('data', 'resetPassword', 'errors')).to eq([])
    expect(user.reload.valid_password?('newpassword456')).to be(true)
  end

  it 'reports a mismatched confirmation rather than picking one of the two' do
    request_code

    result = reset(code: '123456', password: 'newpassword456', confirmation: 'newpassword457')

    expect(result.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['PASSWORDS_MISMATCH'])
    expect(user.reload.valid_password?('password123')).to be(true)
  end

  it 'is bounded by the same attempt limit as any other code' do
    request_code

    PhoneVerification::MAX_ATTEMPTS.times { reset(code: '000000') }
    result = reset(code: '123456')

    expect(result.dig('data', 'resetPassword', 'errors').pluck('code')).to eq(['TOO_MANY_ATTEMPTS'])
    expect(user.reload.valid_password?('password123')).to be(true)
  end

  it 'no longer exposes the Devise email reset route it cannot deliver' do
    expect { Rails.application.routes.recognize_path('/users/password/new') }
      .to raise_error(ActionController::RoutingError)
    expect(Rails.application.routes.url_helpers).not_to respond_to(:new_user_password_path)
  end
end
