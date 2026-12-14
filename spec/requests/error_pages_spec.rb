# frozen_string_literal: true

require 'rails_helper'

# A missing page is the site's own page, with the header and a way back, in the
# language of the address that was asked for; a server error has a page of its
# own that needs neither the database nor the session.
RSpec.describe 'Error pages', type: :request do
  # Tests show Rails' debugging page and raise on a server error; production
  # shows the site's own pages. Switch to that for these examples.
  around do |example|
    env = Rails.application.env_config
    saved = env.slice('action_dispatch.show_detailed_exceptions', 'action_dispatch.show_exceptions')
    env.merge!('action_dispatch.show_detailed_exceptions' => false, 'action_dispatch.show_exceptions' => :all)
    example.run
  ensure
    env.merge!(saved)
  end

  it 'answers an unknown address with a 404 in Russian' do
    get '/no-such-page'

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include(I18n.t('error_pages.not_found.title'), I18n.t('error_pages.find_dentist'))
    expect(response.body).to include('<meta name="robots" content="noindex')
  end

  it 'answers in Kazakh under /kk' do
    get '/kk/no-such-page'

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include('<html lang="kk"', I18n.t('error_pages.not_found.title', locale: :kk))
  end

  it 'answers a form posted to a missing address with the 404, not a CSRF error' do
    with_forgery_protection { post '/no-such-page' }

    expect(response).to have_http_status(:not_found)
  end

  it 'is the 404 page for a record that does not exist, too' do
    get "/dentist/#{SecureRandom.uuid}"

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include(I18n.t('error_pages.not_found.title'))
  end

  it 'has a page of its own for a server error' do
    allow(Clinic).to receive(:approved).and_raise('database is down')

    get '/'

    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).to include(I18n.t('error_pages.internal.title'), I18n.t('error_pages.home'))
  end
end
