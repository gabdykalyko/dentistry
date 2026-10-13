# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # The signed-in dentist's schedule; nil for someone who is not a dentist.
      class MyResolver < ::BaseResolver
        type GQL::Schedules::Type, null: true

        def resolve
          require_current_user!.dentist_profile
        end
      end
    end
  end
end
