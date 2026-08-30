# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class Type < ::Types::BaseObject
        graphql_name 'User'

        field :id, ID, null: false
        field :phone, String, null: false
        # Optional since booking started creating patients from a phone number
        # and nothing else.
        field :email, String, null: true
        field :first_name, String, null: false
        field :last_name, String
        field :role, String, null: false
        field :phone_verified, Boolean, null: false
        field :email_verified, Boolean, null: false

        field :dentist_profile, Dentists::GQL::DentistProfiles::Type, null: true
        field :managed_clinics, [Clinics::GQL::Clinics::Type], null: false

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
      end
    end
  end
end
