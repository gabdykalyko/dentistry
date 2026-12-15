# frozen_string_literal: true

require 'rails_helper'

# What the app's patient screens read besides the clinic page: dentist
# portraits on the cards and the profile, and, on a visit, where to write and
# where to go.
RSpec.describe 'Patient fields for the app', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000961',
                   email: 'fields@example.com', whatsapp: '+77011112233', latitude: 43.24, longitude: 76.91,
                   status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000962', first_name: 'Динара', last_name: 'Омар',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, whatsapp: '+77019998877')
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end

  def with_photo
    dentist.update!(photo: { io: StringIO.new(jpeg_with_exif), filename: 'face.jpg', content_type: 'image/jpeg' })
  end

  it 'gives a card and the profile the portrait as an absolute URL, or nil without one' do
    query = <<~GRAPHQL
      query($id: ID!) {
        dentistCards(citySlug: "almaty") { cards { id photoUrl } }
        dentistDetail(id: $id) { photoUrl }
      }
    GRAPHQL
    expect(graphql_request(query:, variables: { id: dentist.id }).dig('data', 'dentistDetail', 'photoUrl')).to be_nil

    with_photo
    data = graphql_request(query:, variables: { id: dentist.id })['data']

    expect(data.dig('dentistCards', 'cards').sole['photoUrl']).to match(%r{\Ahttps?://[^/]+/rails/active_storage/})
    expect(data.dig('dentistDetail', 'photoUrl')).to match(%r{\Ahttps?://[^/]+/rails/active_storage/})
  end

  it 'gives a patient the WhatsApp numbers and the clinic point for their visit' do
    patient = User.create!(first_name: 'Айгерим', password: 'password123')
    Appointment.create!(patient:, dentist_profile: dentist, clinic:, requested_at: 2.days.from_now.change(hour: 11),
                        status: :pending)
    login_as(patient)

    visit = graphql_request(query: <<~GRAPHQL).dig('data', 'myAppointmentRequests').sole
      query {
        myAppointmentRequests {
          dentistProfile { whatsapp }
          clinic { whatsapp address citySlug latitude longitude }
        }
      }
    GRAPHQL

    expect(visit).to eq('dentistProfile' => { 'whatsapp' => '+77019998877' },
                        'clinic' => { 'whatsapp' => '+77011112233', 'address' => 'ул. Абая 10', 'citySlug' => 'almaty',
                                      'latitude' => 43.24, 'longitude' => 76.91 })
  end
end
