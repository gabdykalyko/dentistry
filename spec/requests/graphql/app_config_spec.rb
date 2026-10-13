# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'appConfig', type: :request do
  it 'gives the app its version gate from the environment, without signing in' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('MOBILE_MIN_VERSION', '1.0.0').and_return('1.2.0')

    config = graphql_request(query: '{ appConfig { minSupportedVersion latestVersion } }').dig('data', 'appConfig')

    expect(config).to eq('minSupportedVersion' => '1.2.0', 'latestVersion' => nil)
  end
end
