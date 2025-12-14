# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class Type < ::Types::BaseObject
        graphql_name 'DentistProfile'

        field :id, ID, null: false
        field :years_of_experience, Integer
        field :bio, String
        field :status, String, null: false

        field :specializations, [Dentists::GQL::Specializations::Type], null: false
        field :clinics, [Clinics::GQL::Clinics::Type], null: false

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
