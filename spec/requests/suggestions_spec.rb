# frozen_string_literal: true

require 'rails_helper'

# "Знаете хорошего врача, которого здесь нет?", the fact on the home page and
# the developer's link: the informal side around the journal.
RSpec.describe 'Suggestions and the informal side', type: :request do
  it 'takes a suggestion with no account and queues it for staff' do
    post '/suggest', params: { suggestion: { dentist_name: 'Айгерим Сапарова', clinic_name: 'Улыбка', comment: 'Не больно' } }

    expect(response.body).to include(I18n.t('suggestions.thanks'))
    expect(Suggestion.sole).to have_attributes(dentist_name: 'Айгерим Сапарова', status: 'new')
  end

  it 'needs a dentist or a clinic to be named' do
    post '/suggest', params: { suggestion: { comment: 'Хороший врач' } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Укажите врача или клинику')
  end

  it 'shows a fact on the home page once one is published' do
    user = User.create!(phone: '+77030001301', first_name: 'В', password: 'password123', password_confirmation: 'password123')
    Post.create!(kind: :fact, title: 'Эмаль — самая твёрдая ткань тела', status: :published,
                 reviewed_by_dentist: DentistProfile.create!(user:, status: :approved))

    get '/'

    expect(response.body).to include(I18n.t('journal.facts.heading'), 'Эмаль — самая твёрдая ткань тела')
  end

  it 'offers "Написать разработчику" only when a Telegram link is configured' do
    get '/journal'
    expect(response.body).not_to include(I18n.t('journal.write_developer'))

    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('DEVELOPER_TELEGRAM_URL', nil).and_return('https://t.me/dentistry_dev')
    get '/journal'
    expect(response.body).to include('https://t.me/dentistry_dev')
  end
end
