# frozen_string_literal: true

require 'rails_helper'

# The dentist's profile in the app: clinics with free times, published cases
# with absolute photo URLs, and reviews.
RSpec.describe 'dentistDetail', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000991', email: 'detail@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000992', first_name: 'Динара', last_name: 'Омар',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active, consultation_price: 8000,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    profile
  end

  def publish(title, status:)
    dentist_case = DentistCase.create!(dentist_profile: dentist, title:, status:)
    photo = dentist_case.photos.build(stage: 'before', view: 'front')
    photo.image.attach(io: StringIO.new(jpeg_with_exif), filename: 'p.jpg', content_type: 'image/jpeg')
    photo.save!
  end

  def detail(id = dentist.id)
    graphql_request(query: <<~GRAPHQL, variables: { id: }).dig('data', 'dentistDetail')
      query($id: ID!) {
        dentistDetail(id: $id) {
          fullName
          clinics { name consultationPrice hasSchedule slots { date times } }
          cases { title photos { stage thumbUrl } }
        }
      }
    GRAPHQL
  end

  it 'gives the app everything a patient decides by' do
    publish('Опубликована', status: :approved)
    publish('На проверке', status: :pending)

    result = detail

    expect(result['fullName']).to eq('Динара Омар')
    expect(result['clinics'].sole).to include('name' => 'Smile City', 'consultationPrice' => 8000, 'hasSchedule' => true)
    expect(result['clinics'].sole['slots']).not_to be_empty
    expect(result['cases'].pluck('title')).to eq(['Опубликована'])
    expect(result['cases'].sole['photos'].sole['thumbUrl']).to match(%r{\Ahttps?://[^/]+/rails/active_storage/})
  end

  it 'lists six times a day and says which days have more' do
    travel_to Time.zone.local(2026, 12, 1, 8) do
      fields = 'clinics { slots { date times } moreTimesOn }'
      clinic_at = lambda do
        graphql_request(query: "query($id: ID!) { dentistDetail(id: $id) { #{fields} } }", variables: { id: dentist.id })
          .dig('data', 'dentistDetail', 'clinics').sole
      end

      full = clinic_at.call
      expect(full['slots'].map { |day| day['times'].size }).to all(eq(6))
      expect(full['moreTimesOn']).to eq(full['slots'].pluck('date'))

      WorkSchedule.update_all(ends_at: '12:00') # rubocop:disable Rails/SkipsModelValidations -- exactly six half hours
      expect(clinic_at.call['moreTimesOn']).to eq([])
    end
  end

  it 'is nil for a dentist who is not approved' do
    dentist.update!(status: :pending)

    expect(detail).to be_nil
  end
end
