# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class Type < ::Types::BaseObject
        graphql_name 'DentistProfile'

        field :id, ID, null: false
        field :bio, String
        field :years_of_experience, Integer
        field :status, String, null: false
        field :submitted_at, GraphQL::Types::ISO8601DateTime
        field :reviewed_at, GraphQL::Types::ISO8601DateTime

        field :specializations, [GQL::Specializations::Type], null: false

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
