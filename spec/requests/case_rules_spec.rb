# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Case publishing rules', type: :request do
  it 'is a public page in both languages' do
    get '/cases/rules'
    expect(response.body).to include(I18n.t('case_rules.heading'), I18n.t('case_rules.consent.sample_heading'))

    get '/kk/cases/rules'
    expect(response.body).to include(I18n.t('case_rules.heading', locale: :kk))
  end
end
