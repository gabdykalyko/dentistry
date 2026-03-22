# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ApprovedResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          require_moderator!
          DentistProfile.approved.includes(:user, :specializations).order(reviewed_at: :desc, created_at: :desc)
        end
      end
    end
  end
end
