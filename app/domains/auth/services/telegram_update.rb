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
        match = START.match(message['text'].to_s)
        login = match && TelegramLogin.find_by(token: match[:token], purpose: match[:purpose])

        if login&.open?
          ask(chat, login)
        elsif match
          say(chat, I18n.t('telegram.bot.link_expired', locale: :ru))
        else
          say(chat, I18n.t('telegram.bot.hello', site: site_url, locale: :ru))
        end
      end

      def ask(chat, login)
        question = if login.invite?
                     I18n.t('telegram.bot.ask_invite', name: ERB::Util.h(login.user.full_name), locale: :ru)
                   else
                     I18n.t('telegram.bot.ask_login', device: device_line(login), locale: :ru)
                   end
        TelegramBot.send_message(chat_id: chat, text: question, reply_markup: { inline_keyboard: [[
                                   { text: I18n.t('telegram.bot.confirm', locale: :ru), callback_data: "ok:#{login.token}" },
                                   { text: I18n.t('telegram.bot.not_me', locale: :ru), callback_data: "no:#{login.token}" }
                                 ]] })
      end

      def device_line(login)
        login.client_info.present? ? I18n.t('telegram.bot.device', device: ERB::Util.h(login.client_info), locale: :ru) : ''
      end

      def on_button(callback)
        verb, token = callback['data'].to_s.split(':', 2)
        login = TelegramLogin.find_by(token:)
        text = if !login&.open? then I18n.t('telegram.bot.link_expired', locale: :ru)
               elsif verb == 'no' then reject(login)
               elsif verb == 'ok' then confirm(login, callback['from'])
               end
        return if text.nil?

        TelegramBot.call('answerCallbackQuery', callback_query_id: callback['id'])
        TelegramBot.call('editMessageText', chat_id: callback.dig('message', 'chat', 'id'),
                                            message_id: callback.dig('message', 'message_id'), text:)
      end

      def reject(login)
        login.update!(status: :rejected)
        I18n.t('telegram.bot.rejected', locale: :ru)
      end

      def confirm(login, from)
        return accept_invite(login, from) if login.invite?

        user = User.find_or_create_from_telegram!(from)
        # The sign-in button carries LegalNote: pressing it accepts the terms.
        user.accept_terms!
        login.update!(user:, status: :confirmed)
        I18n.t('telegram.bot.signed_in', locale: :ru)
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
            return I18n.t('telegram.bot.invite_taken', locale: :ru)
          end
        end
        owner&.sync_telegram_username!(from['username'])
        login.update!(status: :used)
        I18n.t('telegram.bot.invite_accepted', site: site_url, locale: :ru)
      end

      def say(chat, text)
        TelegramBot.send_message(chat_id: chat, text:)
      end

      def site_url
        host = ENV['APP_HOST'].presence || 'localhost:3000'
        "https://#{host}"
      end
    end
  end
end
