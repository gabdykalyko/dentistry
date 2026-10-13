# frozen_string_literal: true

module Auth
  module GQL
    module PushDevices
      # The app calls this after signing in. A token belongs to one phone, and a
      # phone to whoever is signed in on it now, so an existing token moves to
      # the current user rather than failing.
      class RegisterMutation < ::Mutations::BaseMutation
        graphql_name 'RegisterPushDevice'

        argument :token, String, required: true
        argument :platform, String, required: true
        argument :locale, String, required: false

        field :success, Boolean, null: false

        def resolve(token:, platform:, locale: 'ru')
          user = require_current_user!
          device = PushDevice.find_or_initialize_by(token:)
          device.assign_attributes(user:, platform:, locale: %w[ru kk].include?(locale) ? locale : 'ru',
                                   last_seen_at: Time.current)

          { success: device.save }
        end
      end
    end
  end
end
