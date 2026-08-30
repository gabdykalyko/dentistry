# frozen_string_literal: true

module Auth
  module GQL
    module Users
      # Resetting a password by proving the phone, not the mailbox.
      #
      # Devise's :recoverable was enabled and had nothing behind it: no mail
      # delivery, and an email address that is optional in a product where
      # people sign in with a phone number. The reset therefore rides the same
      # one-time code as guest booking — request the code with
      # `requestPhoneVerification`, then send it here with the new password.
      #
      # Known limit: a Bearer token issued before the reset stays valid until it
      # expires, because the denylist revokes tokens one jti at a time and we
      # cannot enumerate the ones outstanding. Browser sessions do end — Devise
      # keys them to a fragment of the password hash.
      class ResetPasswordMutation < ::Mutations::BaseMutation
        graphql_name 'ResetPassword'

        ERROR_CODES = {
          %i[password too_short] => 'PASSWORD_TOO_SHORT',
          %i[password blank] => 'PASSWORD_TOO_SHORT',
          %i[password_confirmation confirmation] => 'PASSWORDS_MISMATCH'
        }.freeze

        argument :phone, String, required: true
        argument :code, String, required: true
        argument :password, String, required: true
        argument :password_confirmation, String, required: true

        field :user, GQL::Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients can ignore it and rely on the session cookie.'
        field :errors, [ErrorType], null: false

        # The order matters. A one-time code is spent the moment it is checked —
        # PhoneVerifier#verify marks the record verified and a second check finds
        # nothing pending — so the new password is validated first. Otherwise a
        # six-character password or a mistyped confirmation would burn the code
        # and cost the person another text to fix a typo. Nothing is leaked by
        # answering "too short" before "wrong code": the password rules are on
        # the form.
        def resolve(phone:, code:, password:, password_confirmation:)
          user = User.find_by(phone: User.normalize_phone_number(phone))
          return error_response('USER_NOT_FOUND', field: 'phone') if user.nil?

          user.password = password
          user.password_confirmation = password_confirmation
          return validation_response(user) unless user.valid?

          change_password(user, code)
        end

        private

        def change_password(user, code)
          verifier = Services::PhoneVerifier.new
          result = verifier.verify(phone: user.phone, code:)
          return error_response(result.error_code, field: code_error_field(result)) unless result.success?

          return validation_response(user) unless user.save

          # Spend the proof as well, so it cannot go on to authorise a booking.
          verifier.consume_verified(phone: user.phone)
          sign_in_user!(user)

          { user: user, token: Auth::Services::AccessTokens.issue(user), errors: [] }
        end

        def validation_response(user)
          { user: nil, token: nil, errors: validation_errors_for(user.errors, code_map: ERROR_CODES) }
        end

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
