# frozen_string_literal: true

module Auth
  module GQL
    module QueryTypeConcern
      extend ActiveSupport::Concern

      included do
        field :current_user, Auth::GQL::Users::Type, null: true,
                                                     description: 'Returns the currently authenticated user'

        def current_user
          context[:current_user]
        end
      end
    end
  end
end
