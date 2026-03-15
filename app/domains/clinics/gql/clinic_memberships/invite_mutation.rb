# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class InviteMutation < ::Mutations::BaseMutation
        graphql_name 'InviteDentistToClinic'

        CLINIC_NOT_FOUND_ERROR = 'CLINIC_NOT_FOUND'
        CLINIC_ACCESS_ERROR = 'CLINIC_ACCESS_DENIED'
        DENTIST_NOT_FOUND_ERROR = 'DENTIST_PROFILE_NOT_FOUND'

        argument :clinic_id, ID, required: true
        argument :dentist_profile_id, ID, required: true

        field :clinic_membership, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(clinic_id:, dentist_profile_id:)
          user = require_current_user!
          clinic = find_clinic(clinic_id)
          return error_response(CLINIC_NOT_FOUND_ERROR) unless clinic
          return error_response(CLINIC_ACCESS_ERROR) unless user.can_manage_clinic?(clinic)

          dentist_profile = find_dentist_profile(dentist_profile_id)
          return error_response(DENTIST_NOT_FOUND_ERROR) unless dentist_profile

          result = memberships_manager.invite(clinic:, dentist_profile:)
          return success_response(result.clinic_membership) if result.success?

          error_response(result.error_code)
        end

        private

        def find_clinic(clinic_id)
          Clinic.find_by(id: clinic_id)
        end

        def find_dentist_profile(dentist_profile_id)
          DentistProfile.find_by(id: dentist_profile_id)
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
