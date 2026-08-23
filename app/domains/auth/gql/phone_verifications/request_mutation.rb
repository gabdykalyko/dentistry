# frozen_string_literal: true

module Auth
  module GQL
    module PhoneVerifications
      class RequestMutation < ::Mutations::BaseMutation
        graphql_name 'RequestPhoneVerification'

        argument :phone, String, required: true

        field :success, Boolean, null: false
        field :errors, [Users::ErrorType], null: false

        def resolve(phone:)
          result = Services::PhoneVerifier.new.issue(phone:, request_ip:)
          return { success: true, errors: [] } if result.success?

          { success: false, errors: [mutation_error(code: result.error_code, field: 'phone')] }
        end
      end
    end
  end
end
