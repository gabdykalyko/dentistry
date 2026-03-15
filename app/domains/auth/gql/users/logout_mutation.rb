# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class LogoutMutation < ::Mutations::BaseMutation
        graphql_name 'LogoutUser'

        field :success, Boolean, null: false

        def resolve
          sign_out_current_user!

          { success: true }
        end
      end
    end
  end
end
