# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class UpdateStatusMutation < ::Mutations::BaseMutation
        graphql_name 'UpdateAppointmentStatus'

        field :appointment, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        argument :id, ID, required: true
        argument :status, String, required: true

        # The rules (who may set which status, from which) live in
        # Appointments::Services::StatusChange, shared with the site.
        def resolve(id:, status:)
          user = require_current_user!
          result = ::Appointments::Services::StatusChange.new(
            user:, appointment: Appointment.find_by(id:), status:, source: context[:api_client] ? 'app' : 'web'
          ).call
          return { appointment: result.appointment, errors: [] } if result.success?
          return { appointment: nil, errors: validation_errors_for(result.errors) } if result.errors.present?

          { appointment: nil, errors: [mutation_error(code: result.error_code, field: result.field)] }
        end
      end
    end
  end
end
