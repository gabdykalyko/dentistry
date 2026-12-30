# frozen_string_literal: true

module Auth
  module Services
    # One update from the bot's webhook.
    #
    # `/start login_<token>` asks the person to confirm a sign-in with two
    # buttons; `/start invite_<token>` asks them to accept a place a clinic's
    # staff made for them in the panel. Everything else gets a short hello. The
    # bot never reads what people write beyond that.
    class TelegramUpdate
      START = %r{\A/start (?<purpose>login|invite)_(?<token>[A-Za-z0-9_-]{32})\z}

      def initialize(update)
        @update = update
      end

      def call
        if (message = @update['message'])
          on_message(message)
        elsif (callback = @update['callback_query'])
          on_button(callback)
        end
      end

      private

      def on_message(message)
        return unless message.dig('chat', 'type') == 'private'

        chat = message.dig('chat', 'id')
        @from_id = message.dig('from', 'id')
        match = START.match(message['text'].to_s)
        login = match && TelegramLogin.find_by(token: match[:token], purpose: match[:purpose])
        @login = login

        if login&.open?
          ask(chat, login)
        elsif match
          say(chat, I18n.t('telegram.bot.link_expired', locale:))
        else
          say(chat, I18n.t('telegram.bot.hello', site: site_url, locale:))
        end
      end

      def ask(chat, login)
        prompt = TelegramLoginPrompt.new(login, locale:)
        TelegramBot.send_message(chat_id: chat, text: prompt.text, reply_markup: { inline_keyboard: prompt.keyboard })
      end

      def on_button(callback)
        verb, token, code = callback['data'].to_s.split(':', 3)
        login = TelegramLogin.find_by(token:)
        @login = login
        @from_id = callback.dig('from', 'id')
        text = decide(login, verb, code, callback['from'])
        return if text.nil?

        TelegramBot.call('answerCallbackQuery', callback_query_id: callback['id'])
        TelegramBot.call('editMessageText', chat_id: callback.dig('message', 'chat', 'id'),
                                            message_id: callback.dig('message', 'message_id'), text:)
      end

      # Under the row's lock, which reads it again: two presses at once must not
      # both find it open, or «Подтвердить» overwrites a refusal. Telegram is
      # answered after the lock is let go.
      def decide(login, verb, code, from)
        expired = -> { I18n.t('telegram.bot.link_expired', locale:) }
        return expired.call unless login

        login.with_lock { login.open? ? answer(login, verb, code, from) : expired.call }
      end

      def answer(login, verb, code, from)
        return reject(login) if verb == 'no'
        return unless verb == 'ok'
        return wrong_code(login) if login.match_code? && !login.code_matches?(code)

        confirm(login, from)
      end

      def reject(login)
        login.update!(status: :rejected)
        I18n.t('telegram.bot.rejected', locale:)
      end

      # One guess: a wrong code (or a button without one) ends the sign-in.
      def wrong_code(login)
        login.update!(status: :rejected)
        I18n.t('telegram.bot.wrong_code', locale:)
      end

      def confirm(login, from)
        return accept_invite(login, from) if login.invite?

        user = User.find_or_create_from_telegram!(from)
        user.remember_locale!(login.locale)
        # The sign-in button carries LegalNote: pressing it accepts the terms.
        user.accept_terms!
        login.update!(user:, status: :confirmed)
        I18n.t('telegram.bot.signed_in', locale:)
      end

      # The panel made this account; the person holding the link becomes it. If
      # their Telegram already has an account, that account takes the roles.
      def accept_invite(login, from)
        owner = User.find_by(telegram_id: from['id'])
        if owner.nil?
          login.user.attach_telegram!(from)
        elsif owner != login.user
          invitee = login.user
          login.update!(user: owner) # before the invitee goes: the row cascades with its user
          unless owner.absorb_invitee!(invitee)
            login.update!(user: invitee)
            return I18n.t('telegram.bot.invite_taken', locale:)
          end
        end
        owner&.sync_telegram_username!(from['username'])
        login.update!(status: :used)
        I18n.t('telegram.bot.invite_accepted', site: site_url, locale:)
      end

      def say(chat, text)
        TelegramBot.send_message(chat_id: chat, text:)
      end

      def site_url
        BotMessage.site_url(locale:)
      end

      # The page the sign-in started from, else what is known of the person.
      def locale
        value = @login&.locale.presence || User.find_by(telegram_id: @from_id)&.locale || @login&.user&.locale
        value == 'kk' ? :kk : :ru
      end
    end
  end
end
