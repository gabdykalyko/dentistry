# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class Type < ::Types::BaseObject
        graphql_name 'ClinicMembership'

        field :id, ID, null: false
        field :status, String, null: false
        field :clinic, ::Clinics::GQL::Clinics::Type, null: false
        field :dentist_profile, ::Dentists::GQL::DentistProfiles::Type, null: false
        field :confirmed_by_clinic_at, GraphQL::Types::ISO8601DateTime, null: true
        field :confirmed_by_dentist_at, GraphQL::Types::ISO8601DateTime, null: true
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
