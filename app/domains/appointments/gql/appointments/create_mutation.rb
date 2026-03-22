# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateAppointmentRequest'

        DENTIST_NOT_FOUND_ERROR = 'DENTIST_NOT_FOUND'
        CLINIC_NOT_FOUND_ERROR = 'CLINIC_NOT_FOUND'
        DENTIST_CLINIC_MISMATCH_ERROR = 'DENTIST_CLINIC_MISMATCH'

        field :appointment, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :dentist_profile_id, ID, required: true
        argument :clinic_id, ID, required: true
        argument :requested_at, GraphQL::Types::ISO8601DateTime, required: true
        argument :comment, String, required: false
        argument :patient_name, String, required: false
        argument :patient_phone, String, required: false

        # rubocop:disable Metrics/MethodLength
        def resolve(dentist_profile_id:, clinic_id:, requested_at:, comment: nil, patient_name: nil, patient_phone: nil)
          patient = current_user
          dentist_profile = find_dentist_profile(dentist_profile_id)
          return error_response(DENTIST_NOT_FOUND_ERROR, field: 'dentistProfileId') unless dentist_profile

          clinic = find_clinic(clinic_id)
          return error_response(CLINIC_NOT_FOUND_ERROR, field: 'clinicId') unless clinic

          return invalid_clinic_response unless active_membership?(dentist_profile, clinic)

          appointment = build_appointment(
            patient:,
            dentist_profile:,
            clinic:,
            requested_at:,
            comment:,
            patient_name:,
            patient_phone:
          )

          return { appointment:, errors: [] } if appointment.save

          {
            appointment: nil,
            errors: validation_errors_for(appointment.errors, code_map: {}).map do |error|
              error[:field] = guest_field_name(error[:field]) if error[:field].present?
              error
            end
          }
        end
        # rubocop:enable Metrics/MethodLength

        private

        def find_dentist_profile(id)
          DentistProfile.approved.find_by(id:)
        end

        def find_clinic(id)
          Clinic.approved.find_by(id:)
        end

        def build_appointment(patient:, dentist_profile:, clinic:, requested_at:, comment:, patient_name:, patient_phone:)
          Appointment.new(
            patient:,
            dentist_profile:,
            clinic:,
            requested_at:,
            comment: comment.presence,
            guest_name: patient.present? ? nil : patient_name&.strip,
            guest_phone: patient.present? ? nil : patient_phone,
            status: :pending
          )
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
            'guest_phone' => 'guestPhone'
          }.fetch(field, field)
        end
      end
    end
  end
end
