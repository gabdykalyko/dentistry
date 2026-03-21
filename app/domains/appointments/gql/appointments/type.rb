# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class Type < ::Types::BaseObject
        graphql_name 'Appointment'

        field :id, ID, null: false
        field :status, String, null: false
        field :requested_at, GraphQL::Types::ISO8601DateTime, null: false
        field :comment, String, null: true
        field :clinic, ::Clinics::GQL::Clinics::Type, null: false
        field :dentist_profile, ::Dentists::GQL::DentistProfiles::Type, null: false
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
