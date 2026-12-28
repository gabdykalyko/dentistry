# frozen_string_literal: true

module Clinics
  module Services
    # A clinic's card: registering one (whoever does it becomes its admin, and
    # the clinic waits for moderation) and changing it (only its admins). The
    # app (CreateClinic, UpdateClinic) and the site (Account::ClinicsController)
    # call it.
    class ClinicCard
      FIELDS = %i[name description city district address coordinates phone email whatsapp].freeze

      Result = Data.define(:clinic, :errors, :error_code) do
        def success? = error_code.nil? && errors.blank?
      end

      def initialize(user)
        @user = user
      end

      def create(attributes)
        clinic = Clinic.new(attributes.slice(*FIELDS))
        clinic.assign_attributes(status: :pending, submitted_at: Time.current, reviewed_at: nil, reviewed_by: nil)
        saved = Clinic.transaction do
          next false unless clinic.save

          ClinicAdmin.create!(clinic:, user: @user, invited_by: @user, status: :active, role: :owner,
                              invited_at: Time.current, accepted_at: Time.current)
        end
        return failure(clinic:, errors: clinic.errors) unless saved

        Result.new(clinic:, errors: nil, error_code: nil)
      end

      def update(clinic, attributes)
        return failure(error_code: 'CLINIC_NOT_FOUND') if clinic.nil?
        return failure(error_code: 'CLINIC_ACCESS_DENIED') unless @user.can_manage_clinic?(clinic)

        clinic.assign_attributes(attributes.slice(*FIELDS))
        # Saving a refused card sends it back to the moderator; the reason
        # stays on it until they decide again.
        clinic.assign_attributes(status: :pending, submitted_at: Time.current, reviewed_at: nil, reviewed_by: nil) if clinic.rejected?
        return failure(clinic:, errors: clinic.errors) unless clinic.save

        Result.new(clinic:, errors: nil, error_code: nil)
      end

      private

      def failure(clinic: nil, errors: nil, error_code: nil)
        Result.new(clinic:, errors:, error_code:)
      end
    end
  end
end
