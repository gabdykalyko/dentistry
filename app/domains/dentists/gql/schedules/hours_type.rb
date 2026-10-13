# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # One stretch of working hours, wall-clock in the clinic's time.
      class HoursType < ::Types::BaseObject
        graphql_name 'WorkingHours'

        field :weekday, Integer, null: false, description: '0 is Sunday, as in Ruby and JavaScript.'
        field :starts_at, String, null: false, description: 'HH:MM'
        field :ends_at, String, null: false, description: 'HH:MM'

        def starts_at = object.starts_at.strftime('%H:%M')
        def ends_at = object.ends_at.strftime('%H:%M')
      end
    end
  end
end
