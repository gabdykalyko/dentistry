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
          user = require_current_user!
          clinic = find_clinic(clinic_id)
          return error_response('CLINIC_NOT_FOUND') if clinic.nil?
          return error_response('CLINIC_ACCESS_DENIED') unless user.can_manage_clinic?(clinic)

          service_variant = find_service_variant(service_variant_id)
          return error_response('SERVICE_VARIANT_NOT_FOUND') if service_variant.nil?

          clinic_service = build_clinic_service(clinic:, service_variant:)
          clinic_service.assign_attributes(price_from:, price_to:, notes:)
          return { clinic_service:, errors: [] } if clinic_service.save

          { clinic_service: nil, errors: validation_errors_for(clinic_service.errors) }
        end

        private

        def find_clinic(clinic_id)
          Clinic.find_by(id: clinic_id)
        end

        def find_service_variant(service_variant_id)
          ServiceVariant.includes(:service).find_by(id: service_variant_id)
        end

        def build_clinic_service(clinic:, service_variant:)
          ClinicService.find_or_initialize_by(
            clinic:,
            service: service_variant.service,
            service_variant:
          )
        end

        def error_response(code)
          { clinic_service: nil, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
