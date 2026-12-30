# frozen_string_literal: true

require 'rails_helper'

# A phone coming back from Telegram can lose the poll's answer. For a minute the
# same secret gets the same sign-in again, and nobody else ever does.
RSpec.describe 'Repeating a collected Telegram sign-in', type: :request do
  let(:token) { SecureRandom.alphanumeric(32) }
  let(:secret) { SecureRandom.alphanumeric(43) }
  let(:user) { User.create!(first_name: 'Айдана', password: 'password123') }
  let!(:login) do
    TelegramLogin.start_login!(token:, secret:).tap { |row| row.update!(status: :confirmed, user:) }
  end

  def poll(with: secret, headers: { 'X-Dentistry-Client' => 'mobile' })
    post '/graphql', params: { query: poll_telegram_login_mutation,
                               variables: { input: { token:, secret: with } } }.to_json,
                     headers: headers.merge('Content-Type' => 'application/json')
    response.parsed_body.dig('data', 'pollTelegramLogin')
  end

  def current_user_id(bearer)
    graphql_request(query: '{ currentUser { id } }', token: bearer).dig('data', 'currentUser', 'id')
  end

  it 'gives the same secret the same token, not a second session' do
    first = poll
    travel(30.seconds) do
      again = poll

      expect(again['status']).to eq('CONFIRMED')
      expect(again['token']).to eq(first['token'])
      expect(current_user_id(again['token'])).to eq(user.id)
    end
  end

  it 'gives it to no other secret' do
    poll

    expect(poll(with: SecureRandom.alphanumeric(43))).to include('status' => 'EXPIRED', 'token' => nil)
  end

  it 'stops after the minute' do
    poll

    travel(TelegramLogin::REPEAT_WINDOW + 1.second) do
      expect(poll).to include('status' => 'EXPIRED', 'token' => nil)
    end
  end

  it 'repeating does not stretch the minute' do
    poll
    travel(40.seconds) { expect(poll['status']).to eq('CONFIRMED') }
    travel(70.seconds) { expect(poll['status']).to eq('EXPIRED') }
  end

  it 'gives nothing after the app signed out, and the token is dead' do
    bearer = poll['token']
    graphql_request(query: 'mutation { logoutUser(input: {}) { success } }', token: bearer)

    expect(poll).to include('status' => 'EXPIRED', 'token' => nil)
    expect(current_user_id(bearer)).to be_nil
  end

  it 'gives nothing after the site signed out' do
    poll(headers: {})
    delete '/users/sign_out'
    expect(response).to be_redirect

    expect(poll(headers: {})).to include('status' => 'EXPIRED')
  end

  it 'gives nothing for a sign-in that was refused' do
    login.update!(status: :rejected, user: nil)

    expect(poll).to include('status' => 'REJECTED', 'token' => nil)
  end

  it 'gives nothing once the account is gone' do
    poll
    user.destroy!

    expect(poll).to include('status' => 'EXPIRED', 'token' => nil)
  end

  it 'signs the browser in again when its first answer was lost' do
    poll(headers: {})
    reset!

    expect(poll(headers: {})['status']).to eq('CONFIRMED')
    get '/account'
    expect(response).to have_http_status(:ok)
  end
end
