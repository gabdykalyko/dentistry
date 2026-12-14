# frozen_string_literal: true

# Procedures: a directory for people who think in terms of the problem rather
# than the speciality, and a landing page per procedure and city — the highest
# intent pages the marketplace has.
class ProceduresController < ApplicationController
  include CanonicalCityPath

  def index
    @grouped_services = Service.order(:category, :name).group_by(&:category)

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
    # The guide above the list: what the procedure is, how it goes, what it
    # costs across the city. Only the first page carries it; the next pages
    # are the list.
    if @page_number == 1
      @guide = @service.guide
      @city_range = Dentists::Services::ProcedureOffers.new(service: @service, city_slug: current_city_slug).city_range
    end
    track_event(:search, **@listing.search_summary)

    @page = PageMetadata.build(
      heading: t('procedures.show.meta_heading', service: @service.name, city: current_city_name),
      description: t('procedures.show.meta', service: @service.name.downcase, city: current_city_name),
      canonical: canonical_url
    )
  end

  private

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
