# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicServices
      class UpsertMutation < ::Mutations::BaseMutation
        graphql_name 'UpsertClinicService'

        argument :clinic_id, ID, required: true
        argument :service_variant_id, ID, required: true
        argument :price_from, Float, required: false
        argument :price_to, Float, required: false
        argument :notes, String, required: false

        field :clinic_service, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(clinic_id:, service_variant_id:, price_from: nil, price_to: nil, notes: nil)
          prices = ::Clinics::Services::ClinicPrices.new(require_current_user!)
          result = prices.add(clinic_id:, service_variant_id:, price_from:, price_to:, notes:)
          return { clinic_service: result.clinic_service, errors: [] } if result.success?
          return { clinic_service: nil, errors: [mutation_error(code: result.error_code)] } if result.error_code

          { clinic_service: nil, errors: validation_errors_for(result.errors) }
        end
      end
    end
  end
end
