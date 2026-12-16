# frozen_string_literal: true

require 'rails_helper'

# The mobile app cannot use the cookie session the web client relies on: it has
# no page to read a CSRF token from and no browser cookie jar. These specs pin
# the Bearer-token path it will use instead.
RSpec.describe 'GraphQL API tokens', type: :request do
  let(:current_user_query) do
    <<~GRAPHQL
      query {
        currentUser {
          id
          phone
        }
      }
    GRAPHQL
  end

  let(:logout_mutation) do
    <<~GRAPHQL
      mutation {
        logoutUser(input: {}) {
          success
        }
      }
    GRAPHQL
  end

  let!(:user) do
    User.create!(
      phone: '+77015550001',
      email: 'token@example.com',
      first_name: 'Aisha',
      password: 'password123',
      password_confirmation: 'password123'
    )
  end

  it 'issues a token on login' do
    result = login_as(user)

    expect(result.dig('data', 'pollTelegramLogin', 'status')).to eq('CONFIRMED')
    expect(result.dig('data', 'pollTelegramLogin', 'token')).to be_present
  end

  it 'authenticates a request carrying the token, with no session involved' do
    token = login_as(user).dig('data', 'pollTelegramLogin', 'token')
    reset! # drops the session cookie, leaving only the token

    result = graphql_request(query: current_user_query, token:)

    expect(result.dig('data', 'currentUser', 'id')).to eq(user.id)
  end

  it 'accepts a token-authenticated request without a CSRF token' do
    token = login_as(user).dig('data', 'pollTelegramLogin', 'token')
    reset!

    with_forgery_protection do
      result = graphql_request(query: current_user_query, token:)

      expect(response).to have_http_status(:ok)
      expect(result.dig('data', 'currentUser', 'id')).to eq(user.id)
    end
  end

  describe 'signing in from an API client' do
    # The bot has confirmed; this is the poll that collects the sign-in.
    def login_from_app(headers)
      token = SecureRandom.alphanumeric(32)
      secret = SecureRandom.alphanumeric(43)
      TelegramLogin.start_login!(token:, secret:).update!(user:, status: :confirmed)

      with_forgery_protection do
        post '/graphql', params: { query: poll_telegram_login_mutation, variables: { input: { token:, secret: } } }.to_json,
                         headers: { 'Content-Type' => 'application/json' }.merge(headers)
      end
    end

    it 'works without a CSRF token when the client says it is one, and hands out a token, not a session' do
      login_from_app('X-Dentistry-Client' => 'mobile')

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.dig('data', 'pollTelegramLogin', 'token')).to be_present
      expect(response.headers['Set-Cookie'].to_s).not_to include('_dentistry_session')
    end

    it 'is still refused for a request that is neither a page nor an API client' do
      login_from_app({})

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  it 'never lets a cookie session stand in for a token on an API request, which skips CSRF' do
    login_as(user)

    host! 'localhost'
    with_forgery_protection do
      post '/graphql', params: { query: current_user_query }, headers: { GraphqlController::API_CLIENT_HEADER => 'x' }
    end

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('data', 'currentUser')).to be_nil
    expect(graphql_request(query: current_user_query).dig('data', 'currentUser', 'id')).to eq(user.id)
  end

  it 'rejects a session-less request with no token' do
    result = graphql_request(query: current_user_query)

    expect(result.dig('data', 'currentUser')).to be_nil
  end

  it 'ignores a token that is not a token' do
    result = graphql_request(query: current_user_query, token: 'not-a-jwt')

    expect(result.dig('data', 'currentUser')).to be_nil
  end

  it 'revokes the token on logout' do
    token = login_as(user).dig('data', 'pollTelegramLogin', 'token')
    reset!

    expect { graphql_request(query: logout_mutation, token:) }
      .to change(JwtDenylist, :count).by(1)

    result = graphql_request(query: current_user_query, token:)
    expect(result.dig('data', 'currentUser')).to be_nil
  end

  it 'does not let one user revoke another user token' do
    other = User.create!(
      phone: '+77015550002',
      email: 'other-token@example.com',
      first_name: 'Bek',
      password: 'password123',
      password_confirmation: 'password123'
    )
    victim_token = login_as(user).dig('data', 'pollTelegramLogin', 'token')
    reset!
    attacker_token = login_as(other).dig('data', 'pollTelegramLogin', 'token')
    reset!

    graphql_request(query: logout_mutation, token: attacker_token)

    result = graphql_request(query: current_user_query, token: victim_token)
    expect(result.dig('data', 'currentUser', 'id')).to eq(user.id)
  end

  it 'drops expired denylist rows' do
    JwtDenylist.create!(jti: SecureRandom.uuid, exp: 2.days.ago)
    fresh = JwtDenylist.create!(jti: SecureRandom.uuid, exp: 2.days.from_now)

    expect { JwtDenylist.purge_expired }.to change(JwtDenylist, :count).by(-1)
    expect(JwtDenylist.exists?(fresh.id)).to be(true)
  end
end
