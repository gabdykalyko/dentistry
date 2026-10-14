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
        # A patient may call off their own visit and nothing else: confirming or
        # completing it is the clinic's word, not theirs.
        PATIENT_STATUSES = %w[cancelled].freeze

        field :appointment, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :id, ID, required: true
        argument :status, String, required: true

        def resolve(id:, status:)
          user = require_current_user!
          appointment = Appointment.find_by(id:)
          return error_response(APPOINTMENT_NOT_FOUND_ERROR, field: 'id') unless appointment

          normalized_status = status.to_s
          allowed = allowed_statuses_for(user, appointment)
          return error_response(APPOINTMENT_ACCESS_DENIED_ERROR) if allowed.empty?
          return error_response(INVALID_APPOINTMENT_STATUS_ERROR, field: 'status') unless allowed.include?(normalized_status)
          unless valid_transition?(appointment.status, normalized_status)
            return error_response(INVALID_APPOINTMENT_STATUS_TRANSITION_ERROR, field: 'status')
          end

          appointment.status = normalized_status
          appointment.responded_at = Time.current
          appointment.scheduled_at = appointment.requested_at if normalized_status == 'confirmed' && appointment.scheduled_at.blank?

          if appointment.save
            track_answer(appointment)
            return { appointment:, errors: [] }
          end

          { appointment: nil, errors: validation_errors_for(appointment.errors) }
        end

        private

        # The clinic's answer, and how long the patient waited for it.
        def track_answer(appointment)
          return unless appointment.confirmed? || appointment.rejected?

          AnalyticsEvent.track(:request_answered, source: context[:api_client] ? 'app' : 'web',
                                                  status: appointment.status,
                                                  hours: ((appointment.responded_at - appointment.created_at) / 1.hour).floor)
        end

        # What this particular person is allowed to do with this particular
        # appointment. Empty means they have no business with it at all.
        def allowed_statuses_for(user, appointment)
          return ALLOWED_STATUSES if manages_appointment?(user, appointment)
          return PATIENT_STATUSES if appointment.patient_id == user.id

          []
        end

        def manages_appointment?(user, appointment)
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
