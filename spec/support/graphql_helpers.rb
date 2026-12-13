# frozen_string_literal: true

module GraphqlHelpers
  def graphql_request(query:, variables: {}, operation_name: nil, token: nil)
    host! 'localhost'

    post '/graphql',
         params: {
           query:,
           variables: variables.to_json,
           operationName: operation_name
         },
         headers: token ? { 'Authorization' => "Bearer #{token}" } : {}

    JSON.parse(response.body)
  end

  # Runs a block with real CSRF protection on, the way development and
  # production behave. The test environment disables it globally.
  def with_forgery_protection
    was_enabled = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = was_enabled
  end

  # Signs in the way the site and the app do: StartTelegramLogin, the bot's
  # confirmation (written straight to the row, as TelegramUpdate would), then
  # PollTelegramLogin — which sets the cookie session and returns a Bearer
  # token at data.pollTelegramLogin.token.
  def login_as(user)
    user.update!(telegram_id: next_telegram_id) if user.telegram_id.nil?
    allow(Auth::Services::TelegramBot).to receive(:username).and_return('dentistry_test_bot')
    token = SecureRandom.alphanumeric(32)
    secret = SecureRandom.alphanumeric(43)

    graphql_request(query: start_telegram_login_mutation, variables: { input: { token:, secret: } })
    TelegramLogin.find_by!(token:).update!(user:, status: :confirmed)
    graphql_request(query: poll_telegram_login_mutation, variables: { input: { token:, secret: } })
  end

  def start_telegram_login_mutation
    <<~GRAPHQL
      mutation StartTelegramLogin($input: StartTelegramLoginInput!) {
        startTelegramLogin(input: $input) { url errors { code field } }
      }
    GRAPHQL
  end

  def poll_telegram_login_mutation
    <<~GRAPHQL
      mutation PollTelegramLogin($input: PollTelegramLoginInput!) {
        pollTelegramLogin(input: $input) { status token user { id firstName telegramUsername } }
      }
    GRAPHQL
  end

  def next_telegram_id
    @next_telegram_id = (@next_telegram_id || 700_000_000) + 1
  end
end

RSpec.configure do |config|
  config.include GraphqlHelpers, type: :request
end
