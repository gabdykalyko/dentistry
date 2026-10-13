# frozen_string_literal: true

module Dentists
  module GQL
    module Overviews
      # The signed-in dentist's overview; nil for someone who is not a dentist.
      class MyResolver < ::BaseResolver
        type GQL::Overviews::Type, null: true

        def resolve
          require_current_user!.dentist_profile
        end
      end
    end
  end
end
