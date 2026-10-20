# frozen_string_literal: true

require 'rails_helper'

# The page to send a clinic after a call: public, in both languages, linked
# from the footer, with a way to reach us when one is configured.
RSpec.describe 'For clinics page', type: :request do
  it 'is there in Russian and Kazakh' do
    get '/for-clinics'
    expect(response.body).to include('Пациенты, которые выбирают вас по делу', 'Мы заполним всё за вас')

    get '/kk/for-clinics'
    expect(response.body).to include('Бәрін біз толтырамыз')
  end

  it 'is linked from the footer of every page' do
    get '/'

    expect(response.body).to include('href="/for-clinics"')
  end

  it 'offers the contacts that are configured' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('DEVELOPER_TELEGRAM_URL', nil).and_return('https://t.me/dentistry_dev')
    allow(ENV).to receive(:fetch).with('SUPPORT_EMAIL', nil).and_return('hello@dentistry.kz')

    get '/for-clinics'

    expect(response.body).to include('https://t.me/dentistry_dev', 'mailto:hello@dentistry.kz')
  end
end
