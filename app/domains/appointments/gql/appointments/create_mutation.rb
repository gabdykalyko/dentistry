# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateAppointmentRequest'

        DENTIST_NOT_FOUND_ERROR = 'DENTIST_NOT_FOUND'
        CLINIC_NOT_FOUND_ERROR = 'CLINIC_NOT_FOUND'
        DENTIST_CLINIC_MISMATCH_ERROR = 'DENTIST_CLINIC_MISMATCH'
        TOO_MANY_REQUESTS_ERROR = 'TOO_MANY_APPOINTMENT_REQUESTS'
        SLOT_TAKEN_ERROR = 'SLOT_UNAVAILABLE'

        field :appointment, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :dentist_profile_id, ID, required: true
        argument :clinic_id, ID, required: true
        argument :requested_at, GraphQL::Types::ISO8601DateTime, required: true
        argument :comment, String, required: false
        argument :service_id, ID, required: false,
                                  description: 'The procedure the patient came for. The clinic may have set how long it takes.'

        # Signed in only: in the beta everyone has an account behind a Telegram
        # sign-in, so there is no guest booking and nothing to prove by code.
        def resolve(dentist_profile_id:, clinic_id:, requested_at:, comment: nil, service_id: nil)
          signed_in = require_current_user!
          dentist_profile = find_dentist_profile(dentist_profile_id)
          return error_response(DENTIST_NOT_FOUND_ERROR, field: 'dentistProfileId') unless dentist_profile

          clinic = find_clinic(clinic_id)
          return error_response(CLINIC_NOT_FOUND_ERROR, field: 'clinicId') unless clinic
          return invalid_clinic_response unless active_membership?(dentist_profile, clinic)

          return error_response(TOO_MANY_REQUESTS_ERROR) if Appointment.patient_limit_reached?(signed_in)

          # Only a procedure this doctor does; anything else is a plain visit.
          service = dentist_profile.services.find_by(id: service_id) if service_id
          create_appointment(signed_in:, dentist_profile:, clinic:, requested_at:, comment:, service:)
        end

        private

        def create_appointment(**attributes)
          result = ::Appointments::Services::RequestCreator.new(**attributes).call
          return error_response(SLOT_TAKEN_ERROR, field: 'requestedAt') if result.conflict?

          appointment = result.appointment
          return { appointment: nil, errors: guest_field_errors(appointment.errors) } unless appointment.persisted?

          AnalyticsEvent.track(:request_created, source: context[:api_client] ? 'app' : 'web', signed_in: true)

          { appointment:, errors: [] }
        end

        def guest_field_errors(errors)
          code_map = { %i[requested_at invalid] => SLOT_TAKEN_ERROR, %i[requested_at taken] => SLOT_TAKEN_ERROR }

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
