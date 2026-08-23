# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class LoginMutation < ::Mutations::BaseMutation
        graphql_name 'LoginUser'

        argument :phone, String, required: true
        argument :password, String, required: true

        field :user, GQL::Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients can ignore it and rely on the session cookie.'
        field :errors, [ErrorType], null: false

        def resolve(phone:, password:)
          user = User.find_by(phone: User.normalize_phone_number(phone))

          return error_response('USER_NOT_FOUND') if user.nil?

          return error_response('INVALID_PASSWORD') unless user.valid_password?(password)

          sign_in_user!(user)

          { user: user, token: Auth::Services::AccessTokens.issue(user), errors: [] }
        end

        private

        def error_response(code)
          { user: nil, token: nil, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
