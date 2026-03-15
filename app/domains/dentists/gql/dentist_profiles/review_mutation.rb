# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ReviewMutation < ::Mutations::BaseMutation
        graphql_name 'ReviewDentistProfile'

        argument :id, ID, required: true
        argument :approve, Boolean, required: true

        field :dentist_profile, Type, null: true
        field :errors, [String], null: false

        def resolve(id:, approve:)
          reviewer = require_moderator!
          dentist_profile = DentistProfile.find_by(id: id)
          return { dentist_profile: nil, errors: ['Профиль врача не найден.'] } if dentist_profile.nil?

          dentist_profile.update!(
            status: approve ? :approved : :rejected,
            reviewed_at: Time.current,
            reviewed_by: reviewer
          )

          { dentist_profile:, errors: [] }
        end
      end
    end
  end
end
