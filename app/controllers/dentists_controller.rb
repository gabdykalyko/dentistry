# frozen_string_literal: true

# Dentist listings and profiles, rendered by Rails: these are the pages the
# marketplace has to be found by.
class DentistsController < ApplicationController
  include CanonicalCityPath
  include Paginated

  # How far ahead the "coming in on" chips reach. Past that a patient is
  # planning, not booking, and the calendar on the profile serves them better.
  DATE_FILTER_HORIZON = 30

  def index
    @specialization = resolve_specialization
    @query = params[:query].presence
    @sort = DentistProfile::SORTS.key?(params[:sort]) ? params[:sort] : nil
    @districts = Clinic.districts_by_slug(current_city_slug)
    @district = params[:district].presence if @districts.key?(params[:district])
    @clinic_id = params[:clinic_id].presence
    @date = resolve_date
    # What the "Filters" button counts on its badge: only the values that
    # survived validation, so an unknown district never inflates it.
    @applied_filters = [@sort, @district, @clinic_id, @date].compact_blank

    @dentists = paginate(listed_dentists)
    @clinics = Clinic.approved.in_city_slug(current_city_slug).order(:name)
    @specializations = Specialization.order(:name)

    load_slot_board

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

    @page = PageMetadata.build(
      heading: show_heading,
      description: show_description,
      canonical: canonical_url
    )
  end

  private

  # One membership per dentist — the clinic the card names — and one board for
  # the whole page, so twenty cards cost two queries rather than a hundred.
  def load_slot_board
    @primary_memberships = @dentists.filter_map do |dentist|
      membership = dentist.clinic_memberships.select(&:active?).min_by(&:created_at)
      [dentist.id, membership] if membership
    end.to_h

    @board = Appointments::Services::SlotBoard.new(@primary_memberships.values)
    @case_counts = DentistCase.approved.where(dentist_profile_id: @dentists.map(&:id)).group(:dentist_profile_id).count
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

  def listed_dentists
    scope = filtered_dentists
    scope = scope.where(id: dentist_ids_free_on(@date)) if @date

    scope.includes(:user, :specializations, clinic_memberships: %i[clinic work_schedules])
  end

  def filtered_dentists
    scope = DentistProfile.approved.in_city_slug(current_city_slug)
    scope = scope.in_district_slug(@district) if @district
    scope = scope.with_specialization_slug(params[:specialization_slug]) if @specialization
    scope = scope.joins(:clinic_memberships).where(clinic_memberships: { clinic_id: @clinic_id }).distinct if @clinic_id
    scope = scope.search(@query) if @query
    scope.sorted_by(@sort)
  end

  # Exact, not "works on that weekday": a day whose every half hour is already
  # taken must not be offered. It costs two queries over the dentists that pass
  # the other filters, which is cheap at this catalogue's size and the first
  # thing to revisit when it is not.
  def dentist_ids_free_on(date)
    memberships = ClinicMembership.active
                                  .where(dentist_profile_id: filtered_dentists.reorder(nil).distinct.pluck(:id))
                                  .includes(:work_schedules)

    Appointments::Services::SlotBoard.new(memberships, dates: [date]).dentist_profile_ids_with_slots
  end

  def resolve_date
    raw = params[:date].presence
    return nil if raw.blank?

    date = Date.parse(raw)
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
