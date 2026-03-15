# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class RequestMutation < ::Mutations::BaseMutation
        graphql_name 'RequestClinicMembership'

        REQUEST_PROFILE_ERROR = 'DENTIST_PROFILE_REQUIRED'
        CLINIC_NOT_FOUND_ERROR = 'CLINIC_NOT_FOUND'

        argument :clinic_id, ID, required: true

        field :clinic_membership, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(clinic_id:)
          dentist_profile = current_dentist_profile
          return error_response(REQUEST_PROFILE_ERROR) unless dentist_profile

          clinic = find_clinic(clinic_id)
          return error_response(CLINIC_NOT_FOUND_ERROR) unless clinic

          result = memberships_manager.request(clinic:, dentist_profile:)
          return success_response(result.clinic_membership) if result.success?

          error_response(result.error_code)
        end

        private

        def current_dentist_profile
          require_current_user!.dentist_profile
        end

        def find_clinic(clinic_id)
          Clinic.find_by(id: clinic_id)
        end

        def memberships_manager
          @memberships_manager ||= ::Clinics::Services::ClinicMembershipsManager.new
        end

        def success_response(membership)
          { clinic_membership: membership, errors: [] }
        end

        def error_response(code, field: nil)
          { clinic_membership: nil, errors: [mutation_error(code:, field:)] }
        end
      end
    end
  end
end
