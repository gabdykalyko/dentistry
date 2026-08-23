# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class RegisterMutation < ::Mutations::BaseMutation
        graphql_name 'RegisterUser'

        ERROR_CODES = {
          %i[phone taken] => 'PHONE_TAKEN',
          %i[phone invalid_phone_format] => 'INVALID_PHONE_FORMAT',
          %i[email taken] => 'EMAIL_TAKEN',
          %i[email invalid] => 'INVALID_EMAIL',
          %i[password too_short] => 'PASSWORD_TOO_SHORT',
          %i[password_confirmation confirmation] => 'PASSWORDS_MISMATCH',
          %i[first_name blank] => 'FIRST_NAME_BLANK'
        }.freeze

        argument :phone, String, required: true
        argument :email, String, required: true
        argument :password, String, required: true
        argument :password_confirmation, String, required: true
        argument :first_name, String, required: true
        argument :last_name, String, required: false

        field :user, GQL::Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients can ignore it and rely on the session cookie.'
        field :errors, [ErrorType], null: false

        def resolve(**attributes)
          user = User.new(attributes)

          if user.save
            sign_in_user!(user)
            { user: user, token: Auth::Services::AccessTokens.issue(user), errors: [] }
          else
            { user: nil, token: nil, errors: validation_errors_for(user.errors, code_map: ERROR_CODES) }
          end
        end
      end
    end
  end
end
