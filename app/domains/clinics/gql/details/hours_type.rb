# frozen_string_literal: true

module Clinics
  module GQL
    module Details
      # One stretch of a weekday when the clinic is open, wall-clock time. The
      # app words the week itself ("пн–пт 09:00–18:00"), in its own language.
      class HoursType < ::Types::BaseObject
        graphql_name 'OpeningHours'

        field :weekday, Integer, null: false, description: '0 is Sunday, as in Ruby and JavaScript.'
        field :opens_at, String, null: false, description: 'HH:MM'
        field :closes_at, String, null: false, description: 'HH:MM'

        def opens_at = object.opens_at.strftime('%H:%M')
        def closes_at = object.closes_at.strftime('%H:%M')
      end
    end
  end
end
