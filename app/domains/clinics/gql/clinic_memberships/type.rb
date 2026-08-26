# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class Type < ::Types::BaseObject
        graphql_name 'ClinicMembership'

        field :id, ID, null: false
        field :status, String, null: false
        field :consultation_price, Integer, null: true,
                                            description: 'Price of a visit to this dentist at this clinic, in tenge.'
        field :clinic, ::Clinics::GQL::Clinics::Type, null: false
        field :dentist_profile, ::Dentists::GQL::DentistProfiles::Type, null: false
        field :confirmed_by_clinic_at, GraphQL::Types::ISO8601DateTime, null: true
        field :confirmed_by_dentist_at, GraphQL::Types::ISO8601DateTime, null: true
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
