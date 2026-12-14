# frozen_string_literal: true

module ApplicationHelper
  # A screen of the app's web build (/app): the cabinet, visits, a request. It
  # opens in the language of the page that links to it.
  def app_screen_path(screen = '')
    path = "/app#{screen}"
    I18n.locale == :kk ? "#{path}?lang=kk" : path
  end
end
