# frozen_string_literal: true

module Auth
  module GQL
    module TelegramLogins
      # "Войти через Telegram", step one. The site makes a random token (it
      # goes into the t.me link) and a secret it keeps, opens the link inside
      # the click, and sends both here. The app has no secure random source, so
      # it sends neither and gets both back: then it opens the link. Either way
      # the client then polls PollMutation until the bot confirms.
      class StartMutation < ::Mutations::BaseMutation
        graphql_name 'StartTelegramLogin'

        argument :token, String, required: false
        argument :secret, String, required: false
        argument :device, String, required: false,
                                  description: 'Which phone the app runs on ("…, iPhone" or "…, Android"). Only the ' \
                                               'platform is read: the bot names the app itself, so a caller cannot ' \
                                               'put its own words into the confirmation. The site leaves it out.'
        argument :shows_code, Boolean, required: false,
                                       description: 'This client shows `code` to the person before they open Telegram. ' \
                                                    'App builds that can, say so; older ones send nothing.'

        field :url, String, null: true, description: 'The t.me link to open (the site has opened it already).'
        field :token, String, null: true, description: 'The login, to poll with: echoed, or made here.'
        field :secret, String, null: true, description: 'Made here only when the client sent none. Keep it; never show it.'
        field :code, String, null: true,
                             description: 'Show it on the sign-in screen: the bot asks the person to press it. ' \
                                          'Null when the bot asks for a plain confirmation.'
        field :errors, [Users::ErrorType], null: false

        def resolve(token: nil, secret: nil, device: nil, shows_code: false)
          bot = Auth::Services::TelegramBot.username
          return failure('TELEGRAM_UNAVAILABLE') if bot.nil?
          return failure('VALIDATION_ERROR') if token.present? ^ secret.present?

          made_here = secret.nil?
          token ||= SecureRandom.alphanumeric(32)
          secret ||= SecureRandom.alphanumeric(43)
          login = TelegramLogin.start_login!(token:, secret:, client_info: app_summary(device) || device_summary,
                                             locale: context[:locale], match_code: match_code?(device, shows_code))
          { url: login.deep_link(bot), token:, secret: (secret if made_here),
            code: login.shown_code, errors: [] }
        rescue ActiveRecord::RecordInvalid, ArgumentError
          failure('VALIDATION_ERROR')
        end

        private

        # The app names its phone in `device`, the site never does. Installed
        # app builds cannot show a code, so they keep the plain button until
        # TELEGRAM_CODE_REQUIRED; newer ones say `shows_code`.
        def match_code?(device, shows_code)
          device.blank? || shows_code || TelegramLogin.code_required?
        end

        def failure(code)
          { url: nil, token: nil, secret: nil, code: nil, errors: [mutation_error(code:)] }
        end

        # What the confirmation says about an app's request. Built here from a
        # closed list: anyone can call this mutation, and free text from the
        # caller ("Приложение StomDoc на вашем iPhone, подтвердите запись")
        # would make a phishing link look like the person's own sign-in.
        def app_summary(device)
          return nil if device.blank?

          os = device[/iPhone|iPad|Android/]
          I18n.t(os ? 'telegram.bot.app_device' : 'telegram.bot.app_device_unknown', os:, locale: context[:locale] || :ru)
        end

        # "Chrome на Windows": enough for the person to recognise their own
        # press, nothing that identifies them.
        def device_summary
          agent = context[:user_agent].to_s
          browser = agent[/Edg|OPR|YaBrowser|Firefox|Chrome|Safari/]
          browser = { 'Edg' => 'Edge', 'OPR' => 'Opera', 'YaBrowser' => 'Яндекс Браузер' }.fetch(browser, browser)
          os = agent[/iPhone|iPad|Android|Windows|Mac OS X|Linux/]
          os = { 'Mac OS X' => 'macOS' }.fetch(os, os)
          [browser, os].compact.join(' на ').presence
        end
      end
    end
  end
end
