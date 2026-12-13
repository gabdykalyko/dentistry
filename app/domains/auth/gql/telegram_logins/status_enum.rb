# frozen_string_literal: true

module Auth
  module GQL
    module TelegramLogins
      class StatusEnum < Types::BaseEnum
        graphql_name 'TelegramLoginStatus'

        value 'PENDING', 'Not confirmed in Telegram yet: ask again.'
        value 'CONFIRMED', 'Signed in: the session or token comes with this answer, once.'
        value 'REJECTED', 'The person pressed «Это не я».'
        value 'EXPIRED', 'Too late, already used, or not this client’s login.'
      end
    end
  end
end
