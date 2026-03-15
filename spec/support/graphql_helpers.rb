# frozen_string_literal: true

module GraphqlHelpers
  def login_mutation
    <<~GRAPHQL
      mutation LoginUser($input: LoginUserInput!) {
        loginUser(input: $input) {
          user {
            id
          }
          errors {
            code
            field
          }
        }
      }
    GRAPHQL
  end

  def graphql_request(query:, variables: {}, operation_name: nil)
    host! 'localhost'

    post '/graphql', params: {
      query:,
      variables: variables.to_json,
      operationName: operation_name
    }

    JSON.parse(response.body)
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
