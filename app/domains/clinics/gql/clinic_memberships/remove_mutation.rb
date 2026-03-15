# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class RemoveMutation < ::Mutations::BaseMutation
        graphql_name 'RemoveClinicMembership'

        argument :id, ID, required: true

        field :success, Boolean, null: false
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(id:)
          user = require_current_user!
          membership = ClinicMembership.find_by(id: id)
          return error_response('CLINIC_MEMBERSHIP_NOT_FOUND') unless membership
          return error_response('CLINIC_MEMBERSHIP_ACCESS_DENIED') unless user.can_manage_clinic?(membership.clinic)

          memberships_manager.remove(membership:)

          { success: true, errors: [] }
        end

        private

        def memberships_manager
          @memberships_manager ||= ::Clinics::Services::ClinicMembershipsManager.new
        end

        def error_response(code)
          { success: false, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
