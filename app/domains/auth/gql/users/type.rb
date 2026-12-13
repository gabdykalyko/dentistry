# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class Type < ::Types::BaseObject
        graphql_name 'User'

        field :id, ID, null: false
        # Optional since the beta went Telegram-only.
        field :phone, String, null: true
        field :telegram_username, String, null: true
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
