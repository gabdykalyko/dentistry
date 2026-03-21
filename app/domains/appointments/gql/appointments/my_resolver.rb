# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class MyResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          require_current_user!
            .appointments
            .includes(:clinic, dentist_profile: :user)
            .recent_first
        end
      end
    end
  end
end
