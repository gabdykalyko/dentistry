# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ListResolver < ::BaseResolver
        type [Type], null: false

        argument :specialization_id, ID, required: false

        def resolve(specialization_id: nil)
          profiles = DentistProfile.approved.includes(:user, :specializations, clinic_memberships: :clinic)
          profiles = profiles.with_specialization(specialization_id) if specialization_id.present?
          profiles.order(updated_at: :desc)
        end
      end
    end
  end
end
