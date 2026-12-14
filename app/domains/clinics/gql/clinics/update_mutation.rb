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
          user = require_current_user!
          clinic = Clinic.find_by(id:)
          return { clinic: nil, errors: [mutation_error(code: 'CLINIC_NOT_FOUND')] } if clinic.nil?

          unless user.can_manage_clinic?(clinic)
            return { clinic: nil, errors: [mutation_error(code: 'CLINIC_ACCESS_DENIED')] }
          end

          clinic.assign_attributes(attributes)
          return { clinic: nil, errors: validation_errors_for(clinic.errors, code_map: ERROR_CODES) } unless clinic.save

          { clinic:, errors: [] }
        end
      end
    end
  end
end
