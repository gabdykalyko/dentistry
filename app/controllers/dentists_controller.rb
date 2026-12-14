# frozen_string_literal: true

# Dentist listings and profiles, rendered by Rails: these are the pages the
# marketplace has to be found by.
class DentistsController < ApplicationController
  include CanonicalCityPath

  # How far ahead the "coming in on" chips reach. Past that a patient is
  # planning, not booking, and the calendar on the profile serves them better.
  DATE_FILTER_HORIZON = Appointments::Services::SlotFinder::HORIZON_DAYS

  def index
    @specialization = resolve_specialization
    @query = params[:query].presence
    @sort = listing_sort
    @districts = Clinic.districts_by_slug(current_city_slug)
    @district = params[:district].presence if @districts.key?(params[:district])
    @clinic_id = params[:clinic_id].presence
    @date = resolve_date
    @quick = Dentists::Services::QuickFilters.from_params(params)
    # What "Сбросить" clears: only the values that survived validation, so an
    # unknown district never counts. "Рядом" has its own chip.
    @applied_filters = [(@sort unless @sort == 'distance'), @district, @clinic_id, @date, *@quick.values].compact_blank

    load_listing
    track_event(:search, **@listing.search_summary)
    @clinics = Clinic.approved.in_city_slug(current_city_slug).order(:name)
    @specializations = Specialization.order(:name)

    @page = PageMetadata.build(heading: index_heading, description: index_description, canonical: canonical_url)
  end

  def show
    @dentist = DentistProfile.approved
                             .includes(:user, :specializations, clinic_memberships: :clinic)
                             .find(params.expect(:id))
    # Approved only: a case is moderated content, and the status column existed
    # while the page showed everything.
    load_cases
    @memberships = @dentist.clinic_memberships.active.includes(:clinic, :work_schedules).order('clinics.name')
    @clinics = @memberships.map(&:clinic)
    @managed_clinics = current_user&.managed_clinics.to_a
    @reviews = @dentist.reviews.visible.includes(:author).recent_first.limit(20)
    @procedure_pages = procedure_pages_for(@all_cases)
    @board = Appointments::Services::SlotBoard.new(@memberships)
    @prices = Dentists::Services::PriceList.for(@memberships)

    @page = PageMetadata.build(heading: show_heading, description: show_description, canonical: canonical_url)
  end

  private

  # The cards come from the same Listing the app's search uses: who is listed,
  # at what price, at which clinic and when they are free cannot drift apart.
  # A page past the end 404s, as elsewhere.
  def load_listing
    @listing = Dentists::Services::Listing.new(
      city_slug: current_city_slug, query: @query, specialization_slug: @specialization&.slug, sort: @sort,
      district_slug: @district, clinic_id: @clinic_id, date: @date, page: params[:page], near: current_near, quick: @quick
    )
    @cards = @listing.cards
    @board = @listing.board
    @total_count = @listing.total_count
    @total_pages = @listing.total_pages
    @page_number = @listing.page
    raise ActiveRecord::RecordNotFound if @page_number > @total_pages && @total_count.positive?
  end

  # Approved only: a case is moderated content. The procedure chips filter by
  # a query parameter rather than script, so they work without JavaScript; the
  # page's canonical stays the unfiltered profile.
  def load_cases
    @all_cases = @dentist.dentist_cases.approved
                         .includes(:service, photos: { image_attachment: :blob })
                         .order(completed_at: :desc, created_at: :desc).to_a
    @case_procedures = @all_cases.filter_map { |dentist_case| case_procedure(dentist_case) }.uniq
    @case_procedure = @case_procedures.find { |slug, _name| slug == params[:procedure] }
    @cases = @case_procedure ? @all_cases.select { |dentist_case| case_procedure(dentist_case) == @case_procedure } : @all_cases
  end

  def case_procedure(dentist_case)
    slug = helpers.case_procedure_slug(dentist_case)
    [slug, dentist_case.procedure_name] if slug
  end

  # A case names its procedure, by catalogue service or, for older cases, as
  # free text. Where that is a real service we link to its landing page in the
  # dentist's city — internal links a search engine can follow, and a reader can
  # act on. Keyed by slug.
  def procedure_pages_for(cases)
    city_slug = @clinics.first&.city_slug
    return {} if city_slug.blank?

    slugs = cases.filter_map { |dentist_case| case_procedure(dentist_case)&.first }.uniq
    return {} if slugs.empty?

    Service.where(slug: slugs).to_h do |service|
      [service.slug, city_service_procedures_path(city_slug:, service_slug: service.slug)]
    end
  end

  def resolve_date
    return nil if params[:date].blank?

    date = Date.parse(params[:date])
    date.between?(Date.current, Date.current + DATE_FILTER_HORIZON) ? date : nil
  rescue Date::Error
    nil
  end

  # An address for a specialization that does not exist must 404, not render an
  # empty list: an indexed soft 404 is worse than an error.
  def resolve_specialization
    return nil if params[:specialization_slug].blank?

    Specialization.by_slug(params[:specialization_slug]).sole
  end

  def index_heading
    city = current_city_name
    return t('dentists.index.heading_specialization', specialization: @specialization.name, city:) if @specialization

    t('dentists.index.heading', city:)
  end

  def index_description
    city = current_city_name
    return t('dentists.index.meta_specialization', specialization: @specialization.name, city:) if @specialization

    t('dentists.index.meta', city:)
  end

  def show_heading
    [@dentist.user.full_name, @dentist.specializations.first&.name].compact.join(', ')
  end

  def show_description
    parts = [@dentist.user.full_name]
    parts << @dentist.specializations.map(&:name).join(', ') if @dentist.specializations.any?
    parts << t('dentists.show.experience_years', count: @dentist.years_of_experience) if @dentist.years_of_experience
    parts << @clinics.map(&:name).join(', ') if @clinics.any?

    t('dentists.show.meta', summary: parts.join(' · '))
  end
end
