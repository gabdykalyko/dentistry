# frozen_string_literal: true

require 'rails_helper'

# /graphql is public: a script gets told to slow down, with a code a client can
# read, while a person polling a sign-in never comes near the limit.
RSpec.describe 'GraphQL rate limits', type: :request do
  before { allow(Auth::Services::TelegramBot).to receive(:username).and_return('dentistry_test_bot') }

  def start_login(ip: '203.0.113.7')
    host! 'localhost'
    post '/graphql', params: { query: start_telegram_login_mutation, variables: { input: {} }.to_json },
                     env: { 'REMOTE_ADDR' => ip }
  end

  it 'limits how often one address can start a sign-in, and answers with a GraphQL error code' do
    expect { 20.times { start_login } }.to change(TelegramLogin, :count).by(20)
    expect(response).to have_http_status(:ok)

    expect { start_login }.not_to change(TelegramLogin, :count)
    expect(response).to have_http_status(:too_many_requests)
    expect(response.parsed_body.dig('errors', 0, 'extensions', 'code')).to eq('TOO_MANY_REQUESTS')

    expect { start_login(ip: '203.0.113.8') }.to change(TelegramLogin, :count).by(1)
  end

  it 'counts other operations against the overall limit only' do
    20.times { start_login }

    graphql_request(query: '{ telegramLoginBot }')
    expect(response).to have_http_status(:ok)
  end

  it 'stops a script hammering any operation' do
    300.times { post '/graphql', params: { query: '{ telegramLoginBot }' }, env: { 'REMOTE_ADDR' => '203.0.113.9' } }
    expect(response).to have_http_status(:ok)

    post '/graphql', params: { query: '{ telegramLoginBot }' }, env: { 'REMOTE_ADDR' => '203.0.113.9' }
    expect(response).to have_http_status(:too_many_requests)
  end
end
