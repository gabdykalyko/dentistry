# frozen_string_literal: true

class ApplicationController < ActionController::Base
  layout 'public'

  # The languages the public site is written in. Not the same as
  # I18n.available_locales, which also carries :en for the Avo staff panel.
  PUBLIC_LOCALES = %i[ru kk].freeze

  # What a first-time visitor gets before they have chosen anything. The product
  # launches in one city; when there is a second, this is only the default.
  DEFAULT_CITY_SLUG = 'almaty'

  # Crawlers read every list on the site, many times a day; counting them as
  # searches would bury the patients.
  CRAWLER = /bot|crawl|spider|slurp|preview|fetch/i

  around_action :switch_locale

  helper_method :current_city_slug, :current_city_name, :available_cities, :alternate_locale_urls, :current_near

  private

  # A funnel event for this request (AnalyticsEvent), unless a crawler sent it.
  def track_event(name, **properties)
    return if request.user_agent.to_s.match?(CRAWLER)

    AnalyticsEvent.track(name, source: AnalyticsEvent.source_of(request), **properties)
  end

  # Where the patient said they are ("Рядом"), rounded to about a hundred
  # metres by GeoPoint. Nil when they did not say.
  def current_near
    return @current_near if defined?(@current_near)

    @current_near = GeoPoint.parse(params[:near])
  end

  # A sort a list accepts: one of the dentist sorts, or distance once there is
  # a point to measure from — which is also what "Рядом" means when nothing
  # else was picked.
  def listing_sort
    return params[:sort] if DentistProfile::SORTS.key?(params[:sort])

    'distance' if current_near && (params[:sort].blank? || params[:sort] == 'distance')
  end

  def switch_locale(&)
    I18n.with_locale(params[:locale] || I18n.default_locale, &)
  end

  # Carries the language into every path helper, so a Kazakh page links to
  # Kazakh pages without every single link having to remember.
  def default_url_options
    I18n.locale == I18n.default_locale ? {} : { locale: I18n.locale }
  end

  # City names keyed by slug, sorted by name. Empty until a clinic is approved
  # somewhere, which is also when the picker has nothing to offer.
  def available_cities
    @available_cities ||= Clinic.cities_by_slug.sort_by(&:last).to_h
  end

  # The city this visit is about: what the address says, else what they picked
  # last time, else the default. Always a slug, even on an empty catalogue —
  # every page builds a link to a city listing, and a nil here took the whole
  # site down the first time it was tried against a database with no approved
  # clinics in it.
  def current_city_slug
    @current_city_slug ||= begin
      known = available_cities.keys
      candidates = [params[:city_slug].presence, cookies[CanonicalCityPath::COOKIE].presence, DEFAULT_CITY_SLUG]

      candidates.find { |slug| known.include?(slug) } || known.first || DEFAULT_CITY_SLUG
    end
  end

  def current_city_name
    available_cities[current_city_slug] || t('city.default_name')
  end

  # `hreflang` for the page being rendered. Search engines need to be told that
  # /dentists/almaty and /kk/dentists/almaty are the same page in two
  # languages, or they treat the Kazakh one as thin duplicate content.
  def alternate_locale_urls
    base = request.path_parameters.merge(request.query_parameters.symbolize_keys)

    PUBLIC_LOCALES.index_with do |locale|
      url_for(base.merge(locale: locale == I18n.default_locale ? nil : locale, only_path: false))
    end
  rescue ActionController::UrlGenerationError
    # A page that cannot name itself in another language simply offers none.
    {}
  end

  # Query parameters are refinements, not pages, so they stay out of the
  # canonical URL — except the page number, which really is a different page.
  def canonical_url
    base = request.original_url.split('?').first
    page = params[:page].to_i

    page > 1 ? "#{base}?page=#{page}" : base
  end
end
