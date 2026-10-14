# frozen_string_literal: true

require 'rails_helper'

# Registration had no coverage at all, which is how it kept creating signed-in
# accounts on phone numbers nobody had answered.
RSpec.describe 'GraphQL registration', type: :request do
  let(:phone) { '+77015550055' }

  let(:register_mutation) do
    <<~GRAPHQL
      mutation RegisterUser($input: RegisterUserInput!) {
        registerUser(input: $input) {
          user { id firstName email }
          token
          errors { code field }
        }
      }
    GRAPHQL
  end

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

  def register(code:, **overrides)
    graphql_request(
      query: register_mutation,
      variables: {
        input: {
          phone:, code:,
          password: 'password123', passwordConfirmation: 'password123',
          firstName: 'Асель', **overrides
        }
      }
    )
  end

  it 'creates and signs in an account when the phone is proved' do
    request_code

    result = register(code: '123456')

    expect(result['errors']).to be_nil
    expect(result.dig('data', 'registerUser', 'errors')).to eq([])
    expect(result.dig('data', 'registerUser', 'token')).to be_present
    expect(User.find_by(phone:)).to have_attributes(first_name: 'Асель', phone_verified: true)
  end

  it 'records that the terms and the consent were accepted, and which version' do
    request_code
    register(code: '123456')

    user = User.find_by(phone:)
    expect(user.terms_version).to eq(Legal::VERSION)
    expect(user.terms_accepted_at).to be_within(1.minute).of(Time.current)
  end

  it 'refuses to create an account on a number nobody answered' do
    result = register(code: '123456')

    expect(result.dig('data', 'registerUser', 'errors').pluck('code')).to eq(['VERIFICATION_NOT_FOUND'])
    expect(User.where(phone:)).to be_empty
  end

  it 'refuses a wrong code' do
    request_code

    result = register(code: '000000')

    expect(result.dig('data', 'registerUser', 'errors')).to eq([{ 'code' => 'INVALID_CODE', 'field' => 'code' }])
    expect(User.where(phone:)).to be_empty
  end

  it 'burns the code, so one text cannot open two accounts' do
    request_code
    register(code: '123456')

    second = register(code: '123456', phone: '+77015550056')

    expect(second.dig('data', 'registerUser', 'errors')).not_to be_empty
  end

  # Email stopped being mandatory when booking started creating patients from a
  # phone number alone; the form and the schema have to agree about that.
  it 'creates an account without an email' do
    request_code

    result = register(code: '123456')

    expect(result['errors']).to be_nil
    expect(result.dig('data', 'registerUser', 'errors')).to eq([])
    expect(result.dig('data', 'registerUser', 'user', 'id')).to be_present
    expect(result.dig('data', 'registerUser', 'user', 'email')).to be_nil
  end

  it 'still rejects a mismatched confirmation' do
    request_code

    result = register(code: '123456', passwordConfirmation: 'somethingelse')

    expect(result.dig('data', 'registerUser', 'errors').pluck('code')).to eq(['PASSWORDS_MISMATCH'])
    expect(User.where(phone:)).to be_empty
  end

  # The account is verified from birth, which is what lets booking trust a
  # signed-in patient without asking for another code.
  it 'lets the new account book without proving the phone again' do
    request_code
    register(code: '123456')

    clinic = Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000090', email: 'smile@example.com', status: :approved
    )
    dentist_user = User.create!(
      phone: '+77030000091', email: 'd@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    dentist = DentistProfile.create!(user: dentist_user, status: :approved)
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )

    result = graphql_request(
      query: <<~GRAPHQL,
        mutation CreateAppointmentRequest($input: CreateAppointmentRequestInput!) {
          createAppointmentRequest(input: $input) { appointment { id } errors { code field } }
        }
      GRAPHQL
      variables: {
        input: {
          dentistProfileId: dentist.id, clinicId: clinic.id,
          requestedAt: 2.days.from_now.iso8601
        }
      }
    )

    expect(result.dig('data', 'createAppointmentRequest', 'errors')).to eq([])
  end
end
