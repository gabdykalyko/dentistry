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
          upsert = ::Dentists::Services::ProfileUpsert.new(require_current_user!)
          result = upsert.call(bio:, years_of_experience:, specialization_ids:)
          return { dentist_profile: result.dentist_profile, errors: [] } if result.success?
          return { dentist_profile: nil, errors: [mutation_error(code: result.error_code)] } if result.error_code

          { dentist_profile: nil, errors: validation_errors_for(result.errors, code_map: ERROR_CODES) }
        end
      end
    end
  end
end
