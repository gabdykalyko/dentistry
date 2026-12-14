# frozen_string_literal: true

# The product after sign-in, in a browser: the Expo app's web build
# (ADR 0001), static files in public/app served under /app. This controller
# serves its one page for every /app address (the app routes on the client),
# with what a static file cannot carry:
# - the CSRF token, because the web build rides the site's cookie session and
#   its mutations are checked like the site's;
# - the bot's @username, so «Войти через Telegram» opens the t.me link inside
#   the click (lib/telegram.web.ts), as the site does;
# - the language, from ?lang= or the page the person came from (/kk/…),
#   remembered in a cookie for the reload that has neither.
#
# The page itself is never cached: a new build must reach everyone at once.
# Its hashed scripts are cached for a year (AppWebCache).
class AppShellController < ApplicationController
  SHELL = Rails.root.join('lib/app_shell/index.html')
  LOCALE_COOKIE = :app_locale

  def show
    return render plain: t('app_shell.not_built'), status: :service_unavailable unless SHELL.exist?

    response.headers['Cache-Control'] = 'no-cache'
    response.headers['X-Robots-Tag'] = 'noindex, nofollow'
    render html: page.html_safe, layout: false # rubocop:disable Rails/OutputSafety
  end

  private

  # The exported index.html with this request's head added. Its markup comes
  # from our own build; the inserted values are escaped by the tag helpers.
  def page
    head = [
      helpers.csrf_meta_tags,
      helpers.tag.meta(name: 'telegram-bot', content: Auth::Services::TelegramBot.username),
      helpers.tag.meta(name: 'robots', content: 'noindex, nofollow')
    ].join("\n")

    File.read(SHELL)
        .sub(/<html lang="[^"]*">/, %(<html lang="#{app_locale}">))
        .sub('</head>', "#{head}\n</head>")
  end

  def app_locale
    locale = [request.query_parameters['lang'], referer_locale, cookies[LOCALE_COOKIE]].find { |value| %w[ru kk].include?(value) } || 'ru'
    cookies[LOCALE_COOKIE] = { value: locale, expires: 1.year, same_site: :lax } if cookies[LOCALE_COOKIE] != locale
    locale
  end

  # A link from the site's Kazakh pages (/kk/…) opens the app in Kazakh; from
  # a Russian page of the site, in Russian. Anything else says nothing.
  def referer_locale
    referer = URI.parse(request.referer.to_s)
    return unless referer.host == request.host

    referer.path.match?(%r{\A/kk(/|\z)}) ? 'kk' : 'ru'
  rescue URI::InvalidURIError
    nil
  end
end
