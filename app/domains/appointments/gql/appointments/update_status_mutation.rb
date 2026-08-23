# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class UpdateStatusMutation < ::Mutations::BaseMutation
        graphql_name 'UpdateAppointmentStatus'

        APPOINTMENT_NOT_FOUND_ERROR = 'APPOINTMENT_NOT_FOUND'
        APPOINTMENT_ACCESS_DENIED_ERROR = 'APPOINTMENT_ACCESS_DENIED'
        INVALID_APPOINTMENT_STATUS_ERROR = 'INVALID_APPOINTMENT_STATUS'
        INVALID_APPOINTMENT_STATUS_TRANSITION_ERROR = 'INVALID_APPOINTMENT_STATUS_TRANSITION'

        ALLOWED_STATUSES = %w[confirmed rejected cancelled completed].freeze

        field :appointment, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :id, ID, required: true
        argument :status, String, required: true

        def resolve(id:, status:)
          user = require_current_user!
          appointment = Appointment.find_by(id:)
          return error_response(APPOINTMENT_NOT_FOUND_ERROR, field: 'id') unless appointment
          return error_response(APPOINTMENT_ACCESS_DENIED_ERROR) unless can_manage_appointment?(user, appointment)

          normalized_status = status.to_s
          return error_response(INVALID_APPOINTMENT_STATUS_ERROR, field: 'status') unless ALLOWED_STATUSES.include?(normalized_status)
          unless valid_transition?(appointment.status, normalized_status)
            return error_response(INVALID_APPOINTMENT_STATUS_TRANSITION_ERROR, field: 'status')
          end

          appointment.status = normalized_status
          appointment.responded_at = Time.current
          appointment.scheduled_at = appointment.requested_at if normalized_status == 'confirmed' && appointment.scheduled_at.blank?

          return { appointment:, errors: [] } if appointment.save

          { appointment: nil, errors: validation_errors_for(appointment.errors) }
        end

        private

        def can_manage_appointment?(user, appointment)
          user.can_manage_clinic?(appointment.clinic) || user.dentist_profile&.id == appointment.dentist_profile_id
        end

        def valid_transition?(current_status, next_status)
          case current_status
          when 'pending'
            %w[confirmed rejected cancelled].include?(next_status)
          when 'confirmed'
            %w[cancelled completed].include?(next_status)
          else
            false
          end
        end

        def error_response(code, field: nil)
          { appointment: nil, errors: [mutation_error(code:, field:)] }
        end
      end
    end
  end
end
