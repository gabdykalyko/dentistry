# frozen_string_literal: true

require 'rails_helper'

# The app signs in with Telegram first (a Bearer token), then books. There is no
# booking without an account in the beta.
RSpec.describe 'Booking from the app', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030001001', email: 'app-booking@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(first_name: 'Врач', password: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end
  let(:patient) { User.create!(first_name: 'Алия', telegram_id: 777_001, password: 'password123') }

  def book(token: nil)
    post '/graphql', headers: { 'Content-Type' => 'application/json', 'X-Dentistry-Client' => 'mobile' }
                       .merge(token ? { 'Authorization' => "Bearer #{token}" } : {}), params: {
                         query: <<~GRAPHQL,
                           mutation($input: CreateAppointmentRequestInput!) {
                             createAppointmentRequest(input: $input) { appointment { id } errors { code } }
                           }
                         GRAPHQL
                         variables: { input: { dentistProfileId: dentist.id, clinicId: clinic.id,
                                               requestedAt: 2.days.from_now.change(hour: 10).iso8601 } }
                       }.to_json
    response.parsed_body
  end

  def app_token
    token = login_as(patient).dig('data', 'pollTelegramLogin', 'token')
    reset!
    token
  end

  it 'books for the signed-in patient, and the visit is in their list' do
    token = app_token
    expect(book(token:).dig('data', 'createAppointmentRequest', 'errors')).to eq([])

    visits = graphql_request(query: '{ myAppointmentRequests { id } }', token:).dig('data', 'myAppointmentRequests')
    expect(visits.size).to eq(1)
  end

  it 'refuses to book without signing in' do
    expect(book.dig('errors', 0, 'extensions', 'code')).to eq('UNAUTHENTICATED')
    expect(Appointment.count).to eq(0)
  end

  it 'counts the request in the funnel, tagged with where it came from, and nothing personal' do
    book(token: app_token)

    created = AnalyticsEvent.find_by!(name: 'request_created')
    expect(created.source).to eq('app')
    expect(created.properties).to eq('signed_in' => true)
    expect(AnalyticsEvent.pluck(:properties).to_s).not_to include('777001', 'Алия')
  end

  it 'records the consent the booking button gave' do
    book(token: app_token)

    expect(patient.reload).to have_attributes(terms_version: Legal::VERSION)
  end
end
