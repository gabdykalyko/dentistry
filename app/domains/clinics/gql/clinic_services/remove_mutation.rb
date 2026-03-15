# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicServices
      class RemoveMutation < ::Mutations::BaseMutation
        graphql_name 'RemoveClinicService'

        argument :id, ID, required: true

        field :success, Boolean, null: false
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(id:)
          user = require_current_user!
          clinic_service = ClinicService.includes(:clinic).find_by(id: id)
          return error_response('CLINIC_SERVICE_NOT_FOUND') if clinic_service.nil?
          return error_response('CLINIC_ACCESS_DENIED') unless user.can_manage_clinic?(clinic_service.clinic)

          clinic_service.destroy!
          { success: true, errors: [] }
        end

        private

        def error_response(code)
          { success: false, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
