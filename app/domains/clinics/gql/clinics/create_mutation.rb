# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateClinic'

        ERROR_CODES = { %i[whatsapp invalid] => 'INVALID_WHATSAPP' }.freeze

        field :clinic, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :name, String, required: true
        argument :description, String, required: false
        argument :city, String, required: true
        argument :address, String, required: true
        argument :phone, String, required: true
        argument :email, String, required: true
        argument :whatsapp, String, required: false,
                                    description: 'WhatsApp number in any spelling; stored as +7XXXXXXXXXX. Empty removes it.'

        def resolve(**attributes)
          result = ::Clinics::Services::ClinicCard.new(require_current_user!).create(attributes)
          return { clinic: result.clinic, errors: [] } if result.success?

          { clinic: nil, errors: validation_errors_for(result.errors, code_map: ERROR_CODES) }
        end
      end
    end
  end
end
