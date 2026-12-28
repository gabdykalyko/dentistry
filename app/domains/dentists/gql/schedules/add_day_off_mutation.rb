# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # "I am not seeing patients from … to …". The dates stop offering free
      # times at once, on the site and in the app. Requests already made for
      # those dates are not touched; they are listed in `affected` and nothing
      # is saved until the dentist sends `keepAppointments`.
      class AddDayOffMutation < ::Mutations::BaseMutation
        graphql_name 'AddDayOff'

        argument :starts_on, GraphQL::Types::ISO8601Date, required: true
        argument :ends_on, GraphQL::Types::ISO8601Date, required: true
        argument :keep_appointments, Boolean, required: false, default_value: false,
                                              description: 'Mark the days although visits are booked on them.'

        field :day_off, DayOffType, null: true
        field :affected, [::Appointments::GQL::Appointments::Type], null: false,
                                                                    description: 'Visits already booked on those dates.'
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(starts_on:, ends_on:, keep_appointments:)
          days = ::Dentists::Services::DaysOff.new(require_current_user!.dentist_profile)
          result = days.add(starts_on:, ends_on:, keep: keep_appointments || [])
          return { day_off: result.day_off, affected: [], errors: [] } if result.success?

          { day_off: nil, affected: result.affected, errors: [mutation_error(code: result.error_code, field: result.field)] }
        end
      end
    end
  end
end
