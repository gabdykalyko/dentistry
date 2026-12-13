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
        field :patient_phone, String, null: true, description: 'Only on requests from before the Telegram-only beta.'
        field :patient_telegram_url, String, null: true,
                                             description: 'Where the clinic writes to the patient: t.me/username or tg://user?id=.'
        field :clinic, ::Clinics::GQL::Clinics::Type, null: false
        field :dentist_profile, ::Dentists::GQL::DentistProfiles::Type, null: false
        field :cancellable, Boolean, null: false,
                                     description: 'The patient may still call this visit off.'
        field :reviewable, Boolean, null: false,
                                    description: 'The patient may leave a review: the visit happened and none was left yet.'
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false

        def patient_name
          return object.guest_name if object.guest_name.present?

          [object.patient&.first_name, object.patient&.last_name].compact.join(' ').presence
        end

        # Names match the GraphQL fields, which cannot end in a question mark.
        def cancellable # rubocop:disable Naming/PredicateMethod
          object.pending? || object.confirmed?
        end

        def reviewable # rubocop:disable Naming/PredicateMethod
          object.completed? && object.review.blank?
        end

        def patient_phone
          object.guest_phone.presence || object.patient&.phone
        end

        def patient_telegram_url
          object.patient&.telegram_url
        end
      end
    end
  end
end
