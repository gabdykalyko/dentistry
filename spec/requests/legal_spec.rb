# frozen_string_literal: true

require 'rails_helper'

# The terms, the consent to processing and the patient's photo consent form:
# public pages in both languages, linked from every page's footer.
RSpec.describe 'Legal documents', type: :request do
  {
    '/terms' => 'Пользовательское соглашение', '/kk/terms' => 'Пайдаланушы келісімі',
    '/consent' => 'Согласие на обработку персональных данных', '/kk/consent' => 'Дербес деректерді өңдеуге келісім',
    '/cases/consent-form' => 'Согласие на публикацию фотографий лечения',
    '/kk/cases/consent-form' => 'Емдеу фотоларын жариялауға келісім'
  }.each do |path, text|
    it "serves #{path}" do
      get path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(text)
    end
  end

  it 'names the operator from the environment, or says who it is until there is one' do
    get '/terms'
    expect(response.body).to include('владелец сервиса Dentistry')

    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('LEGAL_ENTITY_NAME', nil).and_return('ИП Тестов')
    get '/terms'
    expect(response.body).to include('ИП Тестов')
  end

  it 'links the documents from the footer' do
    get '/'

    expect(response.body).to include('href="/terms"', 'href="/consent"', 'href="/privacy"')
  end

  it "shows a clinic's licence on its page" do
    clinic = Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030001101',
                            email: 'licence@example.com', status: :approved, license_number: '№ 21012345 от 12.03.2021')

    get "/clinic/#{clinic.id}"

    expect(response.body).to include('Лицензия на медицинскую деятельность № 21012345 от 12.03.2021')
  end
end
