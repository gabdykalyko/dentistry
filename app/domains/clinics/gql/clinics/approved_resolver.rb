# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class ApprovedResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          require_moderator!
          Clinic.approved.includes(:clinic_branches).order(reviewed_at: :desc, created_at: :desc)
        end
      end
    end
  end
end
