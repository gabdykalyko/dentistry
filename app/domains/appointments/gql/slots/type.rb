# frozen_string_literal: true

module Appointments
  module GQL
    module Slots
      class Type < ::Types::BaseObject
        graphql_name 'AvailableDay'

        field :date, GraphQL::Types::ISO8601Date, null: false
        field :times, [GraphQL::Types::ISO8601DateTime], null: false
      end
    end
  end
end
