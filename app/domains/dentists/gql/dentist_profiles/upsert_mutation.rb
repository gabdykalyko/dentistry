# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class UpsertMutation < ::Mutations::BaseMutation
        graphql_name 'UpsertDentistProfile'

        ERROR_CODES = {
          %i[bio blank] => 'BIO_BLANK',
          %i[years_of_experience greater_than_or_equal_to] => 'INVALID_YEARS_OF_EXPERIENCE'
        }.freeze

        argument :bio, String, required: false
        argument :years_of_experience, Integer, required: false
        argument :specialization_ids, [ID], required: false

        field :dentist_profile, Type, null: true
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(bio: nil, years_of_experience: nil, specialization_ids: [])
          dentist_profile = build_profile(bio:, years_of_experience:)
          specializations = find_specializations(specialization_ids)
          if specializations.nil?
            return { dentist_profile: nil, errors: [mutation_error(code: 'SPECIALIZATIONS_NOT_FOUND')] }
          end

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
          unless dentist_profile.save
            return {
              dentist_profile: nil,
              errors: validation_errors_for(dentist_profile.errors, code_map: ERROR_CODES)
            }
          end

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
