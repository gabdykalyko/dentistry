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
        argument :code, String, required: true,
                                description: 'One-time code sent to the phone by requestPhoneVerification.'
        argument :email, String, required: false
        argument :password, String, required: true
        argument :password_confirmation, String, required: true
        argument :first_name, String, required: true
        argument :last_name, String, required: false

        field :user, GQL::Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients can ignore it and rely on the session cookie.'
        field :errors, [ErrorType], null: false

        # Registration proves the phone, the same way booking does.
        #
        # It used to create an account and sign it in on a number nobody had
        # confirmed, and booking then treated that account as verified — which
        # made a signed-in stranger a cheaper way to fill a clinic's inbox than
        # a guest, who at least had to hold the phone. Every account now starts
        # with a number its owner answered.
        def resolve(code:, **attributes)
          verifier = Services::PhoneVerifier.new
          result = verifier.verify(phone: attributes[:phone], code:)
          return error_response(result.error_code, field: code_error_field(result)) unless result.success?

          user = User.new(**attributes, phone_verified: true)
          return { user: nil, token: nil, errors: validation_errors_for(user.errors, code_map: ERROR_CODES) } unless user.save

          # Spend the proof: it must not go on to authorise a booking as well.
          verifier.consume_verified(phone: user.phone)
          # The registration form says that registering accepts the terms.
          user.accept_terms!
          sign_in_user!(user)

          { user: user, token: Auth::Services::AccessTokens.issue(user), errors: [] }
        end

        private

        def code_error_field(result)
          result.error_code == 'INVALID_PHONE_FORMAT' ? 'phone' : 'code'
        end

        def error_response(code, field:)
          { user: nil, token: nil, errors: [mutation_error(code:, field:)] }
        end
      end
    end
  end
end
