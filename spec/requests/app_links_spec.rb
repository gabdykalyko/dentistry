# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'App links' do
  around do |example|
    saved = ENV.to_h.slice('APPLE_TEAM_ID', 'ANDROID_CERT_SHA256')
    example.run
  ensure
    %w[APPLE_TEAM_ID ANDROID_CERT_SHA256].each { |key| ENV[key] = saved[key] }
  end

  describe 'apple-app-site-association' do
    it 'claims the dentist profile in both languages and the web build\'s screens for the app' do
      ENV['APPLE_TEAM_ID'] = 'ABCDE12345'

      get '/.well-known/apple-app-site-association'

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/json')
      details = response.parsed_body.dig('applinks', 'details', 0)
      expect(details['appIDs']).to eq(['ABCDE12345.kz.dentistry.app'])
      expect(details['components'].reject { |component| component['exclude'] }.pluck('/'))
        .to eq(['/dentist/*', '/kk/dentist/*', '/app', '/app/*'])
    end

    it 'leaves the web build\'s files to the browser, before anything is claimed' do
      ENV['APPLE_TEAM_ID'] = 'ABCDE12345'

      get '/.well-known/apple-app-site-association'

      components = response.parsed_body.dig('applinks', 'details', 0, 'components')
      excluded = components.take_while { |component| component['exclude'] }.pluck('/')
      expect(excluded).to eq(['/app/_expo/*', '/app/assets/*'])
    end

    it 'is not there before the Apple account exists' do
      ENV['APPLE_TEAM_ID'] = nil

      get '/.well-known/apple-app-site-association'

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'assetlinks.json' do
    it 'lists every signing certificate it is given' do
      ENV['ANDROID_CERT_SHA256'] = 'AA:BB, CC:DD'

      get '/.well-known/assetlinks.json'

      target = response.parsed_body.dig(0, 'target')
      expect(target['package_name']).to eq('kz.dentistry.app')
      expect(target['sha256_cert_fingerprints']).to eq(['AA:BB', 'CC:DD'])
    end

    it 'is not there before the app is signed' do
      ENV['ANDROID_CERT_SHA256'] = nil

      get '/.well-known/assetlinks.json'

      expect(response).to have_http_status(:not_found)
    end
  end
end
