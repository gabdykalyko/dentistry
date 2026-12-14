# frozen_string_literal: true

# What a visitor sees when a page does not exist or the server failed:
# the site's own page, in the language of the address they asked for, with a
# way back. Reached through config.exceptions_app, so `request.path` is /404 or
# /500 and the address that failed is in ORIGINAL_FULLPATH.
class ErrorsController < ApplicationController
  # The failed request keeps its method: a POST to a missing address arrives
  # here as a POST, and a CSRF check would turn its 404 into a 422.
  skip_forgery_protection

  # The 500 page must not need what may have just failed: no database, no
  # session, no city. It has a layout of its own.
  def not_found
    @page = PageMetadata.build(heading: t('error_pages.not_found.title'), description: t('error_pages.not_found.body'),
                               canonical: nil, noindex: true)
    render status: :not_found, formats: :html
  end

  def internal_error
    render status: :internal_server_error, layout: 'error', formats: :html
  end

  private

  # The locale of the failed address, not of /404.
  def switch_locale(&)
    original = request.env['ORIGINAL_FULLPATH'].to_s
    locale = original.match?(%r{\A/kk(/|\?|\z)}) ? :kk : I18n.default_locale
    I18n.with_locale(locale, &)
  end

  def default_url_options
    I18n.locale == I18n.default_locale ? {} : { locale: I18n.locale }
  end

  # The other language's version of /404 means nothing.
  def alternate_locale_urls = {}
end
