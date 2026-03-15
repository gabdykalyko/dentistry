# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class RespondMutation < ::Mutations::BaseMutation
        graphql_name 'RespondClinicMembership'

        argument :id, ID, required: true
        argument :approve, Boolean, required: true

        field :clinic_membership, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(id:, approve:)
          user = require_current_user!
          membership = ClinicMembership.find_by(id: id)
          return error_response('CLINIC_MEMBERSHIP_NOT_FOUND') unless membership

          respond_with(response_result_for(user:, membership:, approve:))
        end

        private

        def response_result_for(user:, membership:, approve:)
          return memberships_manager.respond_as_dentist(membership:, approve:) if dentist_can_respond?(user, membership)
          return memberships_manager.respond_as_clinic(membership:, approve:) if clinic_can_respond?(user, membership)

          denied_result
        end

        def dentist_can_respond?(user, membership)
          membership.pending_dentist? && user.dentist_profile&.id == membership.dentist_profile_id
        end

        def clinic_can_respond?(user, membership)
          membership.pending_clinic? && user.can_manage_clinic?(membership.clinic)
        end

        def memberships_manager
          @memberships_manager ||= ::Clinics::Services::ClinicMembershipsManager.new
        end

        def respond_with(result)
          return { clinic_membership: result.clinic_membership, errors: [] } if result.success?

          error_response(result.error_code)
        end

        def denied_result
          ::Clinics::Services::ClinicMembershipsManager::Result.new(error_code: 'CLINIC_MEMBERSHIP_ACCESS_DENIED')
        end

        def error_response(code)
          { clinic_membership: nil, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
