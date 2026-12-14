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

  # "Напишите нам" with nowhere to write read as a dead end: with no contact
  # configured the page says so and points at registering instead.
  it 'offers self-registration, not an invitation to write, when no contact is configured' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('DEVELOPER_TELEGRAM_URL', nil).and_return(nil)
    allow(ENV).to receive(:fetch).with('SUPPORT_EMAIL', nil).and_return(nil)

    get '/for-clinics'

    expect(response.body).to include(I18n.t('for_clinics.contact.body_self'))
    expect(response.body).not_to include(I18n.t('for_clinics.contact.body'), 'mailto:')
  end

  # «Зарегистрироваться самим» must land on the clinic tab of the account,
  # which a brand-new account did not even have; the footer's «Профиль врача»
  # on the doctor tab.
  it 'sends self-registration to the clinic tab and dentists to the doctor tab' do
    get '/for-clinics'
    expect(response.body).to include('href="/account?tab=clinic"', 'href="/account?tab=doctor"')

    get '/kk/for-clinics'
    expect(response.body).to include('href="/kk/account?tab=clinic"')
  end
end
