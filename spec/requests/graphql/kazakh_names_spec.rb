# frozen_string_literal: true

require 'rails_helper'

# The app sends the phone's language in X-Locale: reference lists answer in it.
RSpec.describe 'Speciality names in the app language', type: :request do
  let!(:specialization) { Specialization.create!(name: 'Детский стоматолог', name_kk: 'Балалар стоматологы') }
  let!(:plain) { Specialization.create!(name: 'Ортодонт') }

  def names(locale)
    post '/graphql', params: { query: '{ specializations { name } }' }.to_json,
                     headers: { 'Content-Type' => 'application/json', 'X-Dentistry-Client' => 'mobile', 'X-Locale' => locale }.compact
    response.parsed_body.dig('data', 'specializations').pluck('name')
  end

  it 'answers in Kazakh, and in Russian where there is no Kazakh name' do
    expect(names('kk')).to contain_exactly('Балалар стоматологы', 'Ортодонт')
  end

  it 'answers in Russian without the header, as installed builds always have' do
    expect(names(nil)).to contain_exactly('Детский стоматолог', 'Ортодонт')
    expect(names('ru')).to contain_exactly('Детский стоматолог', 'Ортодонт')
  end

  it 'shows the Kazakh name on the Kazakh site' do
    user = User.create!(first_name: 'Айгуль', last_name: 'Сер', password: 'password123')
    DentistProfile.create!(user:, status: :approved, specializations: [specialization])

    get '/kk'

    expect(response.body).to include('Балалар стоматологы')
  end
end
