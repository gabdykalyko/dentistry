# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class UpdateMutation < ::Mutations::BaseMutation
        graphql_name 'UpdateClinic'

        ERROR_CODES = { %i[whatsapp invalid] => 'INVALID_WHATSAPP' }.freeze

        argument :id, ID, required: true
        argument :name, String, required: true
        argument :description, String, required: false
        argument :city, String, required: true
        argument :address, String, required: true
        argument :phone, String, required: true
        argument :email, String, required: true
        argument :whatsapp, String, required: false,
                                    description: 'WhatsApp number in any spelling; stored as +7XXXXXXXXXX. Empty removes it.'

        field :clinic, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(id:, **attributes)
          result = ::Clinics::Services::ClinicCard.new(require_current_user!).update(Clinic.find_by(id:), attributes)
          return { clinic: result.clinic, errors: [] } if result.success?
          return { clinic: nil, errors: [mutation_error(code: result.error_code)] } if result.error_code

          { clinic: nil, errors: validation_errors_for(result.errors, code_map: ERROR_CODES) }
        end
      end
    end
  end
end
