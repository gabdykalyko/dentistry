# frozen_string_literal: true

require 'rails_helper'

# A clinic's page in the app: the same things as the site's /clinic/:id, in one
# request, with absolute picture URLs.
RSpec.describe 'clinicDetail', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'Семейная клиника', city: 'Алматы', address: 'ул. Абая 10',
                   district: 'Бостандыкский', phone: '+77030000981', email: 'clinic-detail@example.com',
                   whatsapp: '+77011112233', latitude: 43.24, longitude: 76.91, status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000982', first_name: 'Динара', last_name: 'Омар',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 7)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active, consultation_price: 8000,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    profile
  end

  def detail(id = clinic.id)
    graphql_request(query: <<~GRAPHQL, variables: { id: }).dig('data', 'clinicDetail')
      query($id: ID!) {
        clinicDetail(id: $id) {
          name description city citySlug district address latitude longitude phone whatsapp
          ratingAverage reviewsCount logoUrl photoUrls
          openingHours { weekday opensAt closesAt }
          services { priceFrom priceTo service { name } }
          dentists { id fullName photoUrl yearsOfExperience consultationPrice hasSchedule slots { date times } }
          reviews { id }
        }
      }
    GRAPHQL
  end

  it 'gives the app what the clinic page shows' do
    OpeningHour.create!(clinic:, weekday: 1, opens_at: '09:00', closes_at: '18:00')
    service = Service.create!(name: 'Чистка', category: 'Гигиена', slug: 'cleaning-detail')
    ClinicService.create!(clinic:, service:, price_from: 15_000)

    result = detail

    expect(result).to include('name' => 'Smile City', 'district' => 'Бостандыкский', 'whatsapp' => '+77011112233',
                              'latitude' => 43.24, 'longitude' => 76.91, 'logoUrl' => nil, 'photoUrls' => [])
    expect(result['openingHours']).to eq([{ 'weekday' => 1, 'opensAt' => '09:00', 'closesAt' => '18:00' }])
    expect(result['services'].sole).to include('priceFrom' => 15_000.0, 'service' => { 'name' => 'Чистка' })
    expect(result['dentists'].sole).to include('id' => dentist.id, 'fullName' => 'Динара Омар', 'photoUrl' => nil,
                                               'consultationPrice' => 8000, 'hasSchedule' => true)
    expect(result['dentists'].sole['slots']).not_to be_empty
  end

  it 'gives the clinic photos and a dentist portrait as absolute URLs' do
    clinic.photos.attach(io: StringIO.new(jpeg_with_exif), filename: 'hall.jpg', content_type: 'image/jpeg')
    dentist.update!(photo: { io: StringIO.new(jpeg_with_exif), filename: 'face.jpg', content_type: 'image/jpeg' })

    result = detail

    expect(result['photoUrls'].sole).to match(%r{\Ahttps?://[^/]+/rails/active_storage/})
    expect(result['dentists'].sole['photoUrl']).to match(%r{\Ahttps?://[^/]+/rails/active_storage/})
  end

  it 'leaves out a dentist who is not approved' do
    dentist.update!(status: :pending)

    expect(detail['dentists']).to eq([])
  end

  it 'is nil for a clinic that is not approved' do
    clinic.update!(status: :pending)

    expect(detail).to be_nil
  end
end
