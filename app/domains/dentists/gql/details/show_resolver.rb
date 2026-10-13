# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      class ShowResolver < ::BaseResolver
        type Type, null: true

        argument :id, ID, required: true

        def resolve(id:)
          DentistProfile.approved.includes(:user, :specializations).find_by(id:)
        end
      end
    end
  end
end
