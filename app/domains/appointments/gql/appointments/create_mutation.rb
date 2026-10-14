# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateAppointmentRequest'

        DENTIST_NOT_FOUND_ERROR = 'DENTIST_NOT_FOUND'
        CLINIC_NOT_FOUND_ERROR = 'CLINIC_NOT_FOUND'
        DENTIST_CLINIC_MISMATCH_ERROR = 'DENTIST_CLINIC_MISMATCH'
        PHONE_NOT_VERIFIED_ERROR = 'PHONE_NOT_VERIFIED'
        TOO_MANY_REQUESTS_ERROR = 'TOO_MANY_APPOINTMENT_REQUESTS'
        SLOT_TAKEN_ERROR = 'SLOT_UNAVAILABLE'

        field :appointment, Type, null: true
        field :token, String, null: true,
                              description: 'For an API client booking without signing in: a token for the patient account ' \
                                           'the booking created or found from the proved phone, as signing in by code would.'
        field :errors, [::Shared::Errors::Type], null: false

        argument :dentist_profile_id, ID, required: true
        argument :clinic_id, ID, required: true
        argument :requested_at, GraphQL::Types::ISO8601DateTime, required: true
        argument :comment, String, required: false
        argument :patient_name, String, required: false
        argument :patient_phone, String, required: false

        def resolve(dentist_profile_id:, clinic_id:, requested_at:, comment: nil, patient_name: nil, patient_phone: nil)
          signed_in = current_user
          dentist_profile = find_dentist_profile(dentist_profile_id)
          return error_response(DENTIST_NOT_FOUND_ERROR, field: 'dentistProfileId') unless dentist_profile

          clinic = find_clinic(clinic_id)
          return error_response(CLINIC_NOT_FOUND_ERROR, field: 'clinicId') unless clinic
          return invalid_clinic_response unless active_membership?(dentist_profile, clinic)

          unless phone_verified?(patient: signed_in, patient_phone:)
            return error_response(PHONE_NOT_VERIFIED_ERROR, field: 'patientPhone')
          end

          return error_response(TOO_MANY_REQUESTS_ERROR) if request_limit_reached?(patient: signed_in, patient_phone:)

          create_appointment(
            signed_in:, dentist_profile:, clinic:, requested_at:, comment:, patient_name:, patient_phone:
          )
        end

        private

        def create_appointment(**attributes)
          result = ::Appointments::Services::RequestCreator.new(**attributes).call
          return error_response(SLOT_TAKEN_ERROR, field: 'requestedAt') if result.conflict?

          appointment = result.appointment
          return { appointment: nil, errors: guest_field_errors(appointment.errors) } unless appointment.persisted?

          # Spend the verification only once the request actually exists, so a
          # failed save does not force the guest to request a new code.
          phone_verifier.consume_verified(phone: attributes[:patient_phone]) if attributes[:signed_in].blank?
          AnalyticsEvent.track(:request_created, source: context[:api_client] ? 'app' : 'web',
                                                 signed_in: attributes[:signed_in].present?)

          { appointment:, token: patient_token(appointment, signed_in: attributes[:signed_in]), errors: [] }
        end

        def phone_verifier
          @phone_verifier ||= ::Auth::Services::PhoneVerifier.new
        end

        # The app books before anyone has signed in, then needs the patient's
        # account to show "Мои записи". The phone was just proved with a code
        # this request consumed, which is exactly what signing in by code asks
        # for. The site's own patients ride the session instead.
        def patient_token(appointment, signed_in:)
          return nil if signed_in.present? || !context[:api_client] || appointment.patient.nil?

          ::Auth::Services::AccessTokens.issue(appointment.patient)
        end

        # Signed-in patients have already proved their number: registration asks
        # for a code, booking creates its patients from one, and signing in with
        # a code is itself a proof. Everyone else proves the phone they typed, or
        # the inbox becomes a spam target.
        def phone_verified?(patient:, patient_phone:)
          return true if patient.present? || patient_phone.blank?

          phone_verifier.verified?(phone: patient_phone)
        end

        def request_limit_reached?(patient:, patient_phone:)
          return Appointment.patient_limit_reached?(patient) if patient.present?

          Appointment.phone_limit_reached?(patient_phone)
        end

        def guest_field_errors(errors)
          code_map = { %i[requested_at invalid] => SLOT_TAKEN_ERROR }

          validation_errors_for(errors, code_map:).map do |error|
            error[:field] = guest_field_name(error[:field]) if error[:field].present?
            error
          end
        end

        def find_dentist_profile(id)
          DentistProfile.approved.find_by(id:)
        end

        def find_clinic(id)
          Clinic.approved.find_by(id:)
        end

        def active_membership?(dentist_profile, clinic)
          dentist_profile.clinic_memberships.active.exists?(clinic:)
        end

        def invalid_clinic_response
          error_response(DENTIST_CLINIC_MISMATCH_ERROR, field: 'clinicId')
        end

        def error_response(code, field: nil)
          { appointment: nil, errors: [mutation_error(code:, field:)] }
        end

        def guest_field_name(field)
          {
            'guest_name' => 'guestName',
            'guest_phone' => 'guestPhone',
            'requested_at' => 'requestedAt'
          }.fetch(field, field)
        end
      end
    end
  end
end
