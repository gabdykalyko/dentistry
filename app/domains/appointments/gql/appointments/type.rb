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
        field :patient_name, String, null: true
        field :patient_phone, String, null: true
        field :clinic, ::Clinics::GQL::Clinics::Type, null: false
        field :dentist_profile, ::Dentists::GQL::DentistProfiles::Type, null: false
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false

        def patient_name
          return object.guest_name if object.guest_name.present?

          [object.patient&.first_name, object.patient&.last_name].compact.join(' ').presence
        end

        def patient_phone
          object.guest_phone.presence || object.patient&.phone
        end
      end
    end
  end
end
