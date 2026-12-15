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

          result = ::Clinics::Services::ClinicMembershipsManager.new.respond(user:, membership:, approve:)
          return { clinic_membership: result.clinic_membership, errors: [] } if result.success?

          error_response(result.error_code)
        end

        private

        def error_response(code)
          { clinic_membership: nil, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
