# frozen_string_literal: true

module Dentists
  module GQL
    module Specializations
      class Type < ::Types::BaseObject
        graphql_name 'Specialization'

        field :id, ID, null: false
        field :name, String, null: false
        field :slug, String, null: false
        field :category, String

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false

        def name = object.title(context[:locale])
      end
    end
  end
end
