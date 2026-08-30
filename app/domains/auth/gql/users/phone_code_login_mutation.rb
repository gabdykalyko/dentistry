# frozen_string_literal: true

module Auth
  module GQL
    module Users
      # Signing in with a one-time code instead of a password.
      #
      # A patient created by booking has no password they have ever seen — the
      # phone is the account — so without this they could never come back to
      # look at their visits. Professionals keep the password: they sign in
      # often, from a clinic's computer, and a text per login would be a tax.
      #
      # It does not create anything. A code proves that whoever typed it holds
      # that phone; it does not decide that they should have an account. Booking
      # decides that.
      class PhoneCodeLoginMutation < ::Mutations::BaseMutation
        graphql_name 'LoginWithPhoneCode'

        argument :phone, String, required: true
        argument :code, String, required: true

        field :user, GQL::Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients can ignore it and rely on the session cookie.'
        field :errors, [ErrorType], null: false

        def resolve(phone:, code:)
          verifier = Services::PhoneVerifier.new
          result = verifier.verify(phone:, code:)
          return error_response(result.error_code, field: code_error_field(result)) unless result.success?

          user = User.find_by(phone: User.normalize_phone_number(phone))
          return error_response('USER_NOT_FOUND', field: 'phone') if user.nil?

          # Spend the proof: it must not go on to authorise a booking as well.
          verifier.consume_verified(phone: user.phone)
          # Signing in this way is itself a confirmation of the number.
          user.update_column(:phone_verified, true) unless user.phone_verified? # rubocop:disable Rails/SkipsModelValidations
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
