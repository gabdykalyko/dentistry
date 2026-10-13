# frozen_string_literal: true

module Auth
  module GQL
    module Users
      # "Удалить аккаунт" in the app. Deletes a patient's account at once and
      # signs them out; records a professional's request for staff.
      class DeleteAccountMutation < ::Mutations::BaseMutation
        graphql_name 'DeleteAccount'

        field :outcome, String, null: false, description: '"deleted", or "requested" for a professional account'

        def resolve
          user = require_current_user!
          result = Services::AccountDeletion.new(user).call
          sign_out_current_user! if result.deleted?

          { outcome: result.outcome.to_s }
        end
      end
    end
  end
end
