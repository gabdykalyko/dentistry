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
          result = ::Clinics::Services::ClinicPrices.new(require_current_user!).remove(id)
          return { success: true, errors: [] } if result.success?

          { success: false, errors: [mutation_error(code: result.error_code)] }
        end
      end
    end
  end
end
