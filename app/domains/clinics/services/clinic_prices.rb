# frozen_string_literal: true

module Clinics
  module Services
    # A clinic's prices, one per procedure variant: adding a variant that is
    # already listed changes its price. Only the clinic's admins. The app
    # (UpsertClinicService, RemoveClinicService) and the site
    # (Account::ClinicPricesController) call it.
    class ClinicPrices
      Result = Data.define(:clinic_service, :errors, :error_code) do
        def success? = error_code.nil? && errors.blank?
      end

      def initialize(user)
        @user = user
      end

      def add(clinic_id:, service_variant_id:, price_from: nil, price_to: nil, notes: nil)
        clinic = Clinic.find_by(id: clinic_id)
        return failure('CLINIC_NOT_FOUND') if clinic.nil?
        return failure('CLINIC_ACCESS_DENIED') unless @user.can_manage_clinic?(clinic)

        variant = ServiceVariant.includes(:service).find_by(id: service_variant_id)
        return failure('SERVICE_VARIANT_NOT_FOUND') if variant.nil?

        clinic_service = ClinicService.find_or_initialize_by(clinic:, service: variant.service, service_variant: variant)
        clinic_service.assign_attributes(price_from:, price_to:, notes:)
        return Result.new(clinic_service:, errors: nil, error_code: nil) if clinic_service.save

        Result.new(clinic_service: nil, errors: clinic_service.errors, error_code: nil)
      end

      def remove(id)
        clinic_service = ClinicService.includes(:clinic).find_by(id:)
        return failure('CLINIC_SERVICE_NOT_FOUND') if clinic_service.nil?
        return failure('CLINIC_ACCESS_DENIED') unless @user.can_manage_clinic?(clinic_service.clinic)

        clinic_service.destroy!
        Result.new(clinic_service:, errors: nil, error_code: nil)
      end

      private

      def failure(code)
        Result.new(clinic_service: nil, errors: nil, error_code: code)
      end
    end
  end
end
