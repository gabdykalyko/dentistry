# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class Type < ::Types::BaseObject
        graphql_name 'DentistProfile'

        field :id, ID, null: false
        field :first_name, String, null: false
        field :last_name, String, null: true
        field :full_name, String, null: false
        field :bio, String
        field :consultation_price_from, Integer, null: true,
                                                 description: 'Cheapest visit price across the clinics where the dentist works.'
        field :years_of_experience, Integer
        field :whatsapp, String, description: 'The dentist\'s own WhatsApp as +7XXXXXXXXXX, when they gave one.'
        field :status, String, null: false
        field :submitted_at, GraphQL::Types::ISO8601DateTime
        field :reviewed_at, GraphQL::Types::ISO8601DateTime

        field :specializations, [GQL::Specializations::Type], null: false
        field :clinics, [Clinics::GQL::Clinics::Type], null: false

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false

        def first_name
          object.user.first_name
        end

        def last_name
          object.user.last_name
        end

        def full_name
          object.user.full_name
        end

        def clinics
          object.clinic_memberships.active.includes(:clinic).map(&:clinic)
        end
      end
    end
  end
end
