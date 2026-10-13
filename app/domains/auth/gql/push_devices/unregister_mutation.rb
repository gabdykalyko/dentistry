# frozen_string_literal: true

module Auth
  module GQL
    module PushDevices
      # Called on sign-out, before the token is revoked: a phone nobody is signed
      # in on must not keep receiving somebody's requests.
      class UnregisterMutation < ::Mutations::BaseMutation
        graphql_name 'UnregisterPushDevice'

        argument :token, String, required: true

        field :success, Boolean, null: false

        def resolve(token:)
          user = require_current_user!
          user.push_devices.where(token:).delete_all

          { success: true }
        end
      end
    end
  end
end
