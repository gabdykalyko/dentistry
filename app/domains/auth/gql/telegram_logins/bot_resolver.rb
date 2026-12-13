# frozen_string_literal: true

module Auth
  module GQL
    module TelegramLogins
      # The bot's @username, so a client can open the t.me link inside the
      # click (a popup blocker allows that, not one after a round trip). Null
      # when the bot is not configured: then there is no way to sign in.
      class BotResolver < ::BaseResolver
        type String, null: true

        def resolve
          Auth::Services::TelegramBot.username
        end
      end
    end
  end
end
