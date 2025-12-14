# frozen_string_literal: true

module Dentists
  class DentistProfileType < Types::BaseObject
    field :id, ID, null: false
    field :years_of_experience, Integer
    field :bio, String
    field :status, String, null: false

    field :specializations, [Dentists::SpecializationType], null: false
    field :clinics, [Clinics::ClinicType], null: false

    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
  end
end
