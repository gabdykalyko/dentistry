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
    it 'claims the pages the app has a screen for, in both languages, and the old /app addresses' do
      ENV['APPLE_TEAM_ID'] = 'ABCDE12345'

      get '/.well-known/apple-app-site-association'

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/json')
      details = response.parsed_body.dig('applinks', 'details', 0)
      expect(details['appIDs']).to eq(['ABCDE12345.kz.dentistry.app'])
      claimed = details['components'].reject { |component| component['exclude'] }.pluck('/')
      expect(claimed).to include('/dentist/*', '/kk/dentist/*', '/visits', '/kk/account/inbox/*', '/app', '/app/*')
      expect(claimed).not_to include('/account/photo', '/account/details', '/account/delete', '/account/cases')
    end

    # Android reads its list from the app (app.json, built into the app), iOS
    # from the site: one list in two places, so a path claimed on one platform
    # and not the other would open the app on one phone and the site on another.
    it 'claims on iOS exactly what the app claims on Android' do
      filters = JSON.parse(Rails.root.join('mobile/app.json').read).dig('expo', 'android', 'intentFilters')
      android = filters.flat_map { |filter| filter['data'] }.map do |data|
        expect(data).to include('scheme' => 'https', 'host' => 'stomdoc.kz')
        data['path'] || "#{data.fetch('pathPrefix')}*"
      end

      expect(android).to match_array(AppLinksController::PATHS)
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
