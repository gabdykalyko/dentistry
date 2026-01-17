# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class CurrentResolver < ::BaseResolver
        type GQL::Users::Type, null: true

        def resolve
          current_user
        end
      end
    end
  end
end
