# frozen_string_literal: true

module Dentists
  module GQL
    module Cards
      class SlotDayType < ::Types::BaseObject
        graphql_name 'SlotDay'

        field :date, GraphQL::Types::ISO8601Date, null: false
        field :times, [GraphQL::Types::ISO8601DateTime], null: false

        def date = object.first
        def times = object.last
      end
    end
  end
end
