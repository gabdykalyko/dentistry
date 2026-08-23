# frozen_string_literal: true

module Auth
  module GQL
    module PhoneVerifications
      class ConfirmMutation < ::Mutations::BaseMutation
        graphql_name 'ConfirmPhoneVerification'

        argument :phone, String, required: true
        argument :code, String, required: true

        field :verified, Boolean, null: false
        field :errors, [Users::ErrorType], null: false

        def resolve(phone:, code:)
          result = Services::PhoneVerifier.new.verify(phone:, code:)
          return { verified: true, errors: [] } if result.success?

          { verified: false, errors: [mutation_error(code: result.error_code, field: error_field(result))] }
        end

        private

        def error_field(result)
          result.error_code == 'INVALID_PHONE_FORMAT' ? 'phone' : 'code'
        end
      end
    end
  end
end
