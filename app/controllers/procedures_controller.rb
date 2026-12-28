# frozen_string_literal: true

# Procedures: a directory for people who think in terms of the problem rather
# than the speciality, and a landing page per procedure and city — the highest
# intent pages the marketplace has.
class ProceduresController < ApplicationController
  include CanonicalCityPath

  def index
    @grouped_services = Service.grouped

    @page = PageMetadata.build(
      heading: t('procedures.index.meta_heading', city: current_city_name),
      description: t('procedures.index.meta', city: current_city_name),
      canonical: canonical_url
    )
  end

  def show
    @service = Service.by_slug(params[:service_slug]).sole
    @sort = listing_sort
    load_listing
    offers = Dentists::Services::ProcedureOffers.new(service: @service, city_slug: current_city_slug)
    load_clinics(offers)
    # The guide above the list: what the procedure is, how it goes, what it
    # costs across the city. Only the first page carries it; the next pages
    # are the list.
    # Only a text a dentist has checked: until then it waits in the admin queue.
    @guide = @service.guide if @page_number == 1 && @service.guide_reviewed?
    # The city's price range also goes into the title, on every page.
    @city_range = offers.city_range(by_clinic: !@clinic_rows.nil?)
    track_event(:search, **@listing.search_summary)

    @page = PageMetadata.build(heading: show_heading, description: show_description, canonical: canonical_url)
  end

  private

  # X-rays and CT are a clinic's service, and sedation has no dentist to show
  # until somebody ticks it: the page lists the clinics then.
  def load_clinics(offers)
    return unless @service.clinic_only? || (@service.slug == Service::SEDATION && @total_count.zero?)

    @clinic_rows = offers.by_clinic
    @cards = []
    @total_count = 0
  end

  # «Лечение кариеса в Алматы — цены от 15 000 ₸, 12 врачей»: what a patient
  # types, answered in the title. Each part appears only when it is true.
  def show_heading
    service = @service.title
    city = current_city_name
    return t('procedures.show.meta_heading', service:, city:) unless @total_count.positive?

    dentists = t('seo.dentists_count', count: @total_count)
    return t('seo.procedure.title_dentists', service:, city:, dentists:) unless @city_range

    t('seo.procedure.title_prices', service:, city:, dentists:, price: helpers.money(@city_range[:from]))
  end

  def show_description
    city = current_city_name
    return t('procedures.show.meta', service: @service.title.downcase, city:) unless @city_range

    t('seo.procedure.description_prices', service: @service.title, city:,
                                          from: helpers.money(@city_range[:from]), to: helpers.money(@city_range[:to]),
                                          clinics: t('seo.clinics_in', count: @city_range[:clinics]))
  end

  # One list of dentists, the way a patient asks the question: who does this,
  # where, for how much, and when. The same Listing as the dentist list and the
  # app, so a procedure's price and its clinic are worked out in one place.
  def load_listing
    @listing = Dentists::Services::Listing.new(city_slug: current_city_slug, service_slug: @service.slug,
                                               sort: @sort, page: params[:page], near: current_near)
    @cards = @listing.cards
    @board = @listing.board
    @total_count = @listing.total_count
    @total_pages = @listing.total_pages
    @page_number = @listing.page
    raise ActiveRecord::RecordNotFound if @page_number > @total_pages && @total_count.positive?
  end
end
