# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class ReviewMutation < ::Mutations::BaseMutation
        graphql_name 'ReviewClinic'

        argument :id, ID, required: true
        argument :approve, Boolean, required: true

        field :clinic, Type, null: true
        field :errors, [String], null: false

        def resolve(id:, approve:)
          reviewer = require_moderator!
          clinic = Clinic.find_by(id: id)
          return { clinic: nil, errors: ['Клиника не найдена.'] } if clinic.nil?

          clinic.update!(
            status: approve ? :approved : :rejected,
            reviewed_at: Time.current,
            reviewed_by: reviewer
          )

          { clinic:, errors: [] }
        end
      end
    end
  end
end
