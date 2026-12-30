# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      class CaseType < ::Types::BaseObject
        graphql_name 'PublishedCase'

        field :id, ID, null: false
        field :title, String, null: false
        field :description, String
        field :procedure_name, String
        field :visits_count, Integer
        field :price_from, Float
        field :price_to, Float
        field :completed_at, GraphQL::Types::ISO8601DateTime
        field :photos, [PhotoType], null: false
        field :credit, CaseCreditType, description: 'Set when the photos are not this dentist’s own work.'

        def procedure_name = object.procedure_name(context[:locale])
        def price_from = object.price_from&.to_f
        def price_to = object.price_to&.to_f
      end
    end
  end
end
