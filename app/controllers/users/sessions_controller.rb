# frozen_string_literal: true

module Users
  # «Выйти» on the site. Devise's sign-out empties this browser's session, but
  # the session lives in the cookie itself: a copy of the cookie taken before
  # (another computer, a shared one) would go on working. Ending every web
  # session of the account on sign-out is what makes the copy worthless
  # (User#end_web_sessions!). The app's token is not touched: it is revoked by
  # the app's own sign-out (logoutUser).
  class SessionsController < Devise::SessionsController
    def destroy
      if current_user
        current_user.end_web_sessions!
        TelegramLogin.end_repeats!(current_user)
      end
      super
    end
  end
end
