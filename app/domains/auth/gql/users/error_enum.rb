# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class ErrorEnum < Types::BaseEnum
        graphql_name 'AuthErrorCode'

        value 'USER_NOT_FOUND'
        value 'INVALID_PASSWORD'
        value 'PHONE_TAKEN'
        value 'INVALID_PHONE_FORMAT'
        value 'EMAIL_TAKEN'
        value 'INVALID_EMAIL'
        value 'PASSWORD_TOO_SHORT'
        value 'PASSWORDS_MISMATCH'
        value 'FIRST_NAME_BLANK'
        value 'VALIDATION_ERROR'

        # Telegram sign-in
        value 'TELEGRAM_UNAVAILABLE'
      end
    end
  end
end
