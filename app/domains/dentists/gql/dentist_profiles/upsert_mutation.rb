# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class UpsertMutation < ::Mutations::BaseMutation
        graphql_name 'UpsertDentistProfile'

        argument :bio, String, required: false
        argument :years_of_experience, Integer, required: false
        argument :specialization_ids, [ID], required: false

        field :dentist_profile, Type, null: true
        field :errors, [String], null: false

        def resolve(bio: nil, years_of_experience: nil, specialization_ids: [])
          dentist_profile = build_profile(bio:, years_of_experience:)
          specializations = find_specializations(specialization_ids)
          return { dentist_profile: nil, errors: ['Некоторые специализации не найдены.'] } if specializations.nil?

          persist_profile(dentist_profile, specializations)
        end

        private

        def build_profile(bio:, years_of_experience:)
          user = require_current_user!
          dentist_profile = user.dentist_profile || user.build_dentist_profile(status: :pending)
          dentist_profile.assign_attributes(
            bio:,
            years_of_experience:,
            submitted_at: Time.current
          )
          reset_review!(dentist_profile) if dentist_profile.new_record?
          dentist_profile
        end

        def find_specializations(specialization_ids)
          specializations = Specialization.where(id: specialization_ids)
          missing_ids = specialization_ids.map(&:to_s) - specializations.pluck(:id)
          return if missing_ids.any?

          specializations
        end

        def persist_profile(dentist_profile, specializations)
          return { dentist_profile: nil, errors: dentist_profile.errors.full_messages } unless dentist_profile.save

          dentist_profile.specializations = specializations
          { dentist_profile:, errors: [] }
        end

        def reset_review!(dentist_profile)
          dentist_profile.reviewed_at = nil
          dentist_profile.reviewed_by = nil
        end
      end
    end
  end
end
