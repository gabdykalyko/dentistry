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
          dentist = require_current_user!.dentist_profile
          return { day_off: nil, errors: [mutation_error(code: 'NOT_A_DENTIST')] } if dentist.nil?
          return { day_off: nil, errors: [mutation_error(code: 'IN_THE_PAST', field: 'endsOn')] } if ends_on < Date.current

          day_off = dentist.days_off.create(starts_on:, ends_on:)
          return { day_off:, errors: [] } if day_off.persisted?

          { day_off: nil, errors: [mutation_error(code: 'VALIDATION_ERROR', field: 'endsOn')] }
        end
      end
    end
  end
end
