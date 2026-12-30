# frozen_string_literal: true

module Auth
  module Services
    # What the bot asks when a link is opened: the words and the buttons.
    class TelegramLoginPrompt
      def initialize(login, locale:)
        @login = login
        @locale = locale
      end

      def text
        return I18n.t('telegram.bot.ask_invite', name: ERB::Util.h(@login.user.full_name), locale: @locale) if @login.invite?

        key = @login.match_code? ? 'telegram.bot.ask_login_code' : 'telegram.bot.ask_login'
        I18n.t(key, device: device_line, locale: @locale)
      end

      # A sign-in with a code offers three codes and no plain «Подтвердить».
      def keyboard
        not_me = button('not_me', "no:#{@login.token}")
        return [[button('confirm', "ok:#{@login.token}"), not_me]] unless @login.match_code?

        [@login.code_choices.map { |code| { text: code, callback_data: "ok:#{@login.token}:#{code}" } }, [not_me]]
      end

      private

      def button(key, data)
        { text: I18n.t("telegram.bot.#{key}", locale: @locale), callback_data: data }
      end

      def device_line
        return '' if @login.client_info.blank?

        I18n.t('telegram.bot.device', device: ERB::Util.h(@login.client_info), locale: @locale)
      end
    end
  end
end
