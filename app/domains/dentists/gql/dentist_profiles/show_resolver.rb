# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ShowResolver < ::BaseResolver
        type Type, null: true

        argument :id, ID, required: true

        def resolve(id:)
          DentistProfile.approved.includes(:user, :specializations, clinic_memberships: :clinic).find_by(id: id)
        end
      end
    end
  end
end
