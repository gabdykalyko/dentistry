# frozen_string_literal: true

require 'rails_helper'

# The app books before anyone has signed in. The proved phone makes the patient
# account, and the app gets that account's token, as signing in by code would.
RSpec.describe 'Booking from the app', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030001001', email: 'app-booking@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030001002', first_name: 'Врач', password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end

  def book(headers)
    verify_phone!('+77771230001')
    post '/graphql', headers: { 'Content-Type' => 'application/json' }.merge(headers), params: {
      query: <<~GRAPHQL,
        mutation($input: CreateAppointmentRequestInput!) {
          createAppointmentRequest(input: $input) { appointment { id } token errors { code } }
        }
      GRAPHQL
      variables: { input: { dentistProfileId: dentist.id, clinicId: clinic.id, requestedAt: 2.days.from_now.iso8601,
                            patientName: 'Алия', patientPhone: '+77771230001' } }
    }.to_json
    response.parsed_body.dig('data', 'createAppointmentRequest')
  end

  it 'hands the app a token for the patient the booking created, good for their visits' do
    token = book('X-Dentistry-Client' => 'mobile')['token']
    reset!

    visits = graphql_request(query: '{ myAppointmentRequests { id } }', token:).dig('data', 'myAppointmentRequests')

    expect(token).to be_present
    expect(visits.size).to eq(1)
  end

  it 'gives the site no token: its patients ride the session' do
    expect(book({})['token']).to be_nil
  end

  it 'counts the code and the request in the funnel, tagged with where they came from, and nothing personal' do
    book('X-Dentistry-Client' => 'mobile')

    expect(AnalyticsEvent.where(name: 'code_sent').count).to eq(1)
    created = AnalyticsEvent.find_by!(name: 'request_created')
    expect(created.source).to eq('app')
    expect(created.properties).to eq('signed_in' => false)
    expect(AnalyticsEvent.pluck(:properties).to_s).not_to include('77771230001', 'Алия')
  end

  it 'records the consent the booking button gave, on the patient it created' do
    book('X-Dentistry-Client' => 'mobile')

    expect(User.find_by(phone: '+77771230001')).to have_attributes(terms_version: Legal::VERSION)
  end
end
