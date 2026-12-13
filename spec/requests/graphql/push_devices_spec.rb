# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Push devices', type: :request do
  let(:user) { User.create!(phone: '+77030000821', first_name: 'Врач', password: 'password123', password_confirmation: 'password123') }
  let(:register) do
    'mutation($input: RegisterPushDeviceInput!) { registerPushDevice(input: $input) { success } }'
  end
  let(:unregister) do
    'mutation($input: UnregisterPushDeviceInput!) { unregisterPushDevice(input: $input) { success } }'
  end

  def token_for(person)
    login_as(person).dig('data', 'pollTelegramLogin', 'token').tap { reset! }
  end

  it 'registers the phone for whoever is signed in, and moves a token that changed hands' do
    other = User.create!(phone: '+77030000822', first_name: 'Другой', password: 'password123', password_confirmation: 'password123')
    PushDevice.create!(user: other, token: 'ExponentPushToken[abc]', platform: :ios, last_seen_at: 1.day.ago)

    result = graphql_request(query: register, token: token_for(user),
                             variables: { input: { token: 'ExponentPushToken[abc]', platform: 'android', locale: 'kk' } })

    expect(result.dig('data', 'registerPushDevice', 'success')).to be(true)
    expect(PushDevice.sole).to have_attributes(user_id: user.id, platform: 'android', locale: 'kk')
  end

  it 'refuses something that is not an Expo push token' do
    result = graphql_request(query: register, token: token_for(user),
                             variables: { input: { token: 'nonsense', platform: 'ios' } })

    expect(result.dig('data', 'registerPushDevice', 'success')).to be(false)
    expect(PushDevice.count).to eq(0)
  end

  it 'needs a signed-in user' do
    result = graphql_request(query: register, variables: { input: { token: 'ExponentPushToken[x]', platform: 'ios' } })

    expect(result['errors'].first.dig('extensions', 'code')).to eq('UNAUTHENTICATED')
  end

  it 'forgets the phone on sign-out' do
    PushDevice.create!(user:, token: 'ExponentPushToken[mine]', platform: :ios, last_seen_at: Time.current)

    graphql_request(query: unregister, token: token_for(user), variables: { input: { token: 'ExponentPushToken[mine]' } })

    expect(PushDevice.count).to eq(0)
  end
end
