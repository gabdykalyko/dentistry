# frozen_string_literal: true

# /account was the React account area. The cabinet is the app now (ADR 0001,
# its web build at /app), so an old link — a bookmark, a message, another
# site — lands on the same screen there, in the language it came in. The app
# asks a stranger to sign in and then opens that screen.
class AccountController < ApplicationController
  SCREENS = { 'doctor' => '/doctor', 'clinic' => '/clinics', 'patient' => '/visits' }.freeze

  def show
    redirect_to helpers.app_screen_path(SCREENS.fetch(params[:tab].to_s, '/profile'))
  end
end
