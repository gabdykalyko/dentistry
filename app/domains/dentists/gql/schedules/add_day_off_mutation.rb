# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # "I am not seeing patients from … to …". The dates stop offering free
      # times at once, on the site and in the app. Requests already made for
      # those dates are not touched: the clinic answers them like any other.
      class AddDayOffMutation < ::Mutations::BaseMutation
        graphql_name 'AddDayOff'

        argument :starts_on, GraphQL::Types::ISO8601Date, required: true
        argument :ends_on, GraphQL::Types::ISO8601Date, required: true

        field :day_off, DayOffType, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(starts_on:, ends_on:)
          result = ::Dentists::Services::DaysOff.new(require_current_user!.dentist_profile).add(starts_on:, ends_on:)
          return { day_off: result.day_off, errors: [] } if result.success?

          { day_off: nil, errors: [mutation_error(code: result.error_code, field: result.field)] }
        end
      end
    end
  end
end
