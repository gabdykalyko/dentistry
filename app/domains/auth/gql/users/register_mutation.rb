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
        field :errors, [ErrorType], null: false

        def resolve(**attributes)
          user = User.new(attributes)

          if user.save
            sign_in_user!(user)
            { user: user, errors: [] }
          else
            { user: nil, errors: map_validation_errors(user.errors) }
          end
        end

        private

        def map_validation_errors(errors)
          errors.map do |error|
            { code: error_code_for(error.attribute, error.type), field: error.attribute.to_s }
          end
        end

        def error_code_for(attribute, type)
          ERROR_CODES.fetch([attribute, type], 'VALIDATION_ERROR')
        end
      end
    end
  end
end
