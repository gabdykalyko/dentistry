# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateClinic'

        argument :name, String, required: true
        argument :description, String, required: false
        argument :city, String, required: true
        argument :address, String, required: true
        argument :phone, String, required: true
        argument :email, String, required: true

        field :clinic, Type, null: true
        field :errors, [String], null: false

        def resolve(**attributes)
          user = require_current_user!
          clinic = Clinic.new(attributes)
          clinic.assign_attributes(status: :pending, submitted_at: Time.current, reviewed_at: nil, reviewed_by: nil)
          return { clinic: nil, errors: clinic.errors.full_messages } unless clinic.save

          create_admin_link!(clinic, user)

          { clinic:, errors: [] }
        end

        private

        def create_admin_link!(clinic, user)
          ClinicAdmin.create!(
            clinic:,
            user:,
            invited_by: user,
            status: :active,
            invited_at: Time.current,
            accepted_at: Time.current
          )
        end
      end
    end
  end
end
