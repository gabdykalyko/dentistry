# frozen_string_literal: true

module Auth
  module GQL
    module TelegramLogins
      # "Войти через Telegram", step two, asked every couple of seconds. Once
      # the bot has confirmed, the first poll that brings the right secret signs
      # in: a cookie session for the site, a token for the app. For a minute after
      # (REPEAT_WINDOW) the same secret gets the same sign-in again, in case the
      # answer was lost; signing out ends that.
      class PollMutation < ::Mutations::BaseMutation
        graphql_name 'PollTelegramLogin'

        argument :token, String, required: true
        argument :secret, String, required: true

        field :status, StatusEnum, null: false
        field :user, Users::Type, null: true
        field :token, String, null: true,
                              description: 'Bearer token for API clients. Browser clients rely on the session cookie.'
        field :csrf_token, String, null: true,
                                   description: 'For a browser that signed in without reloading: the CSRF token of the new session.'

        def resolve(token:, secret:)
          login = TelegramLogin.login.find_by(token:)
          return answer('EXPIRED') unless login&.secret_matches?(secret)
          return sign_in(login.reload) if login.confirmed? && login.claim!
          return sign_in(login) if login.reload.repeatable?
          return answer('REJECTED') if login.rejected?
          return answer('EXPIRED') unless login.open?

          answer('PENDING')
        end

        private

        def sign_in(login)
          user = login.user
          sign_in_user!(user)
          { status: 'CONFIRMED', user:, token: Auth::Services::AccessTokens.issue(user, id: login.session_id, at: login.collected_at),
            csrf_token: context[:csrf_token]&.call }
        end

        def answer(status)
          { status:, user: nil, token: nil, csrf_token: nil }
        end
      end
    end
  end
end
