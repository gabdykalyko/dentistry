# frozen_string_literal: true

module GraphqlHelpers
  def login_mutation
    <<~GRAPHQL
      mutation LoginUser($input: LoginUserInput!) {
        loginUser(input: $input) {
          user {
            id
          }
          token
          errors {
            code
            field
          }
        }
      }
    GRAPHQL
  end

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

  # Walks a phone through the real request/confirm mutations, with the generated
  # code pinned so the spec can type it back in.
  def verify_phone!(phone, code: '123456')
    allow(PhoneVerification).to receive(:generate_code).and_return(code)

    request_result = graphql_request(
      query: <<~GRAPHQL,
        mutation RequestPhoneVerification($input: RequestPhoneVerificationInput!) {
          requestPhoneVerification(input: $input) { success errors { code field } }
        }
      GRAPHQL
      variables: { input: { phone: } }
    )

    confirm_result = graphql_request(
      query: <<~GRAPHQL,
        mutation ConfirmPhoneVerification($input: ConfirmPhoneVerificationInput!) {
          confirmPhoneVerification(input: $input) { verified errors { code field } }
        }
      GRAPHQL
      variables: { input: { phone:, code: } }
    )

    [request_result, confirm_result]
  end

  def login_as(user, password: 'password123')
    graphql_request(
      query: login_mutation,
      variables: {
        input: {
          phone: user.phone,
          password:
        }
      }
    )
  end
end

RSpec.configure do |config|
  config.include GraphqlHelpers, type: :request
end
