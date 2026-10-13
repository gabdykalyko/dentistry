# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Privacy policy', type: :request do
  it 'is a public page in both languages, linked from every page' do
    get '/privacy'
    expect(response.body).to include(I18n.t('privacy.heading'), I18n.t('privacy.rights.items').first)

    get '/kk/privacy'
    expect(response.body).to include(I18n.t('privacy.heading', locale: :kk))

    get '/'
    expect(response.body).to include('href="/privacy"')
  end
end
