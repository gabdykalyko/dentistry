# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ReviewMutation < ::Mutations::BaseMutation
        graphql_name 'ReviewDentistProfile'

        argument :id, ID, required: true
        argument :approve, Boolean, required: true

        field :dentist_profile, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(id:, approve:)
          dentist_profile = find_dentist_profile(id)
          return not_found_response if dentist_profile.nil?

          dentist_profile.update!(
            status: approve ? :approved : :rejected,
            reviewed_at: Time.current,
            reviewed_by: require_moderator!
          )

          { dentist_profile:, errors: [] }
        end

        private

        def find_dentist_profile(id)
          DentistProfile.find_by(id:)
        end

        def not_found_response
          { dentist_profile: nil, errors: [mutation_error(code: 'DENTIST_PROFILE_NOT_FOUND')] }
        end
      end
    end
  end
end
