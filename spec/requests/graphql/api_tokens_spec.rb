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

    expect(result.dig('data', 'loginUser', 'errors')).to be_empty
    expect(result.dig('data', 'loginUser', 'token')).to be_present
  end

  it 'issues no token when the credentials are wrong' do
    result = graphql_request(
      query: login_mutation,
      variables: { input: { phone: user.phone, password: 'wrong-password' } }
    )

    expect(result.dig('data', 'loginUser', 'token')).to be_nil
    expect(result.dig('data', 'loginUser', 'errors').pluck('code')).to eq(['INVALID_PASSWORD'])
  end

  it 'authenticates a request carrying the token, with no session involved' do
    token = login_as(user).dig('data', 'loginUser', 'token')
    reset! # drops the session cookie, leaving only the token

    result = graphql_request(query: current_user_query, token:)

    expect(result.dig('data', 'currentUser', 'id')).to eq(user.id)
  end

  it 'accepts a token-authenticated request without a CSRF token' do
    token = login_as(user).dig('data', 'loginUser', 'token')
    reset!

    with_forgery_protection do
      result = graphql_request(query: current_user_query, token:)

      expect(response).to have_http_status(:ok)
      expect(result.dig('data', 'currentUser', 'id')).to eq(user.id)
    end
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
    token = login_as(user).dig('data', 'loginUser', 'token')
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
    victim_token = login_as(user).dig('data', 'loginUser', 'token')
    reset!
    attacker_token = login_as(other).dig('data', 'loginUser', 'token')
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
