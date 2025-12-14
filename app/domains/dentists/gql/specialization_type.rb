# frozen_string_literal: true

module Dentists
  class SpecializationType < Types::BaseObject
    field :id, ID, null: false
    field :name, String, null: false
    field :category, String

    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
  end
end
