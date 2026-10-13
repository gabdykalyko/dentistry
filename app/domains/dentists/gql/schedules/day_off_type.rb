# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      class DayOffType < ::Types::BaseObject
        graphql_name 'DayOff'

        field :id, ID, null: false
        field :starts_on, GraphQL::Types::ISO8601Date, null: false
        field :ends_on, GraphQL::Types::ISO8601Date, null: false
      end
    end
  end
end
