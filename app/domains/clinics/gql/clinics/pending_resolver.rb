# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class PendingResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          require_moderator!
          Clinic.pending.includes(:clinic_branches).order(submitted_at: :desc, created_at: :desc)
        end
      end
    end
  end
end
