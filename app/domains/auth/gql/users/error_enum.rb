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

        # Phone verification
        value 'TOO_MANY_CODE_REQUESTS'
        value 'CODE_DELIVERY_FAILED'
        value 'VERIFICATION_NOT_FOUND'
        value 'INVALID_CODE'
        value 'TOO_MANY_ATTEMPTS'
      end
    end
  end
end
