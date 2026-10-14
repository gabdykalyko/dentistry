# frozen_string_literal: true

require 'rails_helper'

# "Рядом": with a point in the address the list puts the nearest dentists first
# and says how far each one is; the app's search does the same.
RSpec.describe 'Near me', type: :request do
  let!(:far_clinic) { clinic('Далёкая', '+77030000701', coordinates: '43.240518, 76.889871') }
  let!(:near_clinic) { clinic('Близкая', '+77030000702', coordinates: '43.256537, 76.946374') }
  let!(:unplaced_clinic) { clinic('Без координат', '+77030000703', coordinates: nil) }

  def clinic(name, phone, coordinates:)
    Clinic.create!(name:, description: 'x', city: 'Алматы', address: "#{name}, ул. Абая 1", phone:,
                   email: "#{phone.delete('+')}@example.com", status: :approved, coordinates:)
  end

  def dentist(first_name, phone, clinic)
    user = User.create!(phone:, first_name:, last_name: 'Тест', password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
  end

  before do
    dentist('Далёкий', '+77030000711', far_clinic)
    dentist('Близкий', '+77030000712', near_clinic)
    dentist('Безадресный', '+77030000713', unplaced_clinic)
  end

  it 'puts the nearest first, says how far, and sends a clinic without coordinates last' do
    get '/dentists/almaty', params: { near: '43.257,76.947' }

    body = response.body
    expect(body.index('Близкий Тест')).to be < body.index('Далёкий Тест')
    expect(body.index('Далёкий Тест')).to be < body.index('Безадресный Тест')
    expect(body).to include('50 м от вас', '5,0 км от вас')
  end

  it 'ignores a point that is not one, and shows no distances' do
    get '/dentists/almaty', params: { near: 'here' }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include('от вас')
  end

  it 'links every clinic to 2GIS' do
    get '/dentists/almaty'

    expect(response.body).to include('https://2gis.kz/almaty/search/')
  end

  it 'sorts the app search by distance too' do
    result = graphql_request(query: <<~GRAPHQL)
      { dentistCards(citySlug: "almaty", nearLatitude: 43.257, nearLongitude: 76.947) { cards { fullName distanceKm } } }
    GRAPHQL

    cards = result.dig('data', 'dentistCards', 'cards')
    expect(cards.pluck('fullName')).to eq(['Близкий Тест', 'Далёкий Тест', 'Безадресный Тест'])
    expect(cards.first['distanceKm']).to be < 0.1
    expect(cards.last['distanceKm']).to be_nil
  end

  it 'reads coordinates pasted from a map, and refuses nonsense' do
    expect([near_clinic.latitude.to_f, near_clinic.longitude.to_f]).to eq([43.256537, 76.946374])

    near_clinic.coordinates = 'где-то тут'
    expect(near_clinic).not_to be_valid
  end

  it 'puts the located clinics of the page on the map, and only those' do
    get '/dentists/almaty'

    island = response.parsed_body.at_css('[data-island="clinic-map"]')
    names = JSON.parse(island['data-props'])['points'].pluck('name')
    expect(names).to contain_exactly('Близкая', 'Далёкая')
  end

  it "shows a clinic's own page with its map and a 2GIS link, and no map without coordinates" do
    get "/clinic/#{near_clinic.id}"
    expect(response.parsed_body.at_css('[data-island="clinic-map"]')).to be_present
    expect(response.body).to include('Открыть в 2ГИС')

    get "/clinic/#{unplaced_clinic.id}"
    expect(response.parsed_body.at_css('[data-island="clinic-map"]')).to be_nil
  end
end
