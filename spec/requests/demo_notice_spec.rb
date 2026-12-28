# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The demo note' do
  let(:notice_ru) { I18n.t('demo_notice', locale: :ru) }
  let(:notice_kk) { I18n.t('demo_notice', locale: :kk) }

  it 'is on the pages in both languages, the error page included, when DEMO_DATA is on' do
    allow(Rails.configuration.x).to receive(:demo_data).and_return(true)

    { '/' => notice_ru, '/kk' => notice_kk, '/dentists/almaty' => notice_ru, '/kk/clinics/almaty' => notice_kk,
      '/visits' => notice_ru, '/dentists/nowhere' => notice_ru }.each do |path, notice|
      get path
      expect(response.body).to include(notice), path
    end
  end

  it 'is nowhere otherwise' do
    get '/'

    expect(response.body).not_to include('data-demo-notice')
  end

  it 'is on the staff panel too' do
    allow(Rails.configuration.x).to receive(:demo_data).and_return(true)
    login_as(User.create!(first_name: 'Мод', role: :moderator, password: 'password123'))

    get '/admin/queue'

    expect(response.body).to include('data-demo-notice')
  end
end
