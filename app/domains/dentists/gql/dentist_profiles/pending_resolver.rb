# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class PendingResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          require_moderator!
          DentistProfile.pending.includes(:user, :specializations).order(submitted_at: :desc, created_at: :desc)
        end
      end
    end
  end
end
