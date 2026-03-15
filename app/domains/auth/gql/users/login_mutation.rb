# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class LoginMutation < ::Mutations::BaseMutation
        graphql_name 'LoginUser'

        argument :phone, String, required: true
        argument :password, String, required: true

        field :user, GQL::Users::Type, null: true
        field :errors, [ErrorType], null: false

        def resolve(phone:, password:)
          user = User.find_by(phone: User.normalize_phone_number(phone))

          return { user: nil, errors: [{ code: 'USER_NOT_FOUND' }] } if user.nil?

          return { user: nil, errors: [{ code: 'INVALID_PASSWORD' }] } unless user.valid_password?(password)

          sign_in_user!(user)

          { user: user, errors: [] }
        end
      end
    end
  end
end
