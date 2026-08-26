# frozen_string_literal: true

# Dentist listings and profiles, rendered by Rails: these are the pages the
# marketplace has to be found by.
class DentistsController < ApplicationController
  include CanonicalCityPath
  include Paginated

  def index
    @city = resolve_city
    @specialization = resolve_specialization
    @query = params[:query].presence
    @sort = DentistProfile::SORTS.key?(params[:sort]) ? params[:sort] : nil
    @districts = @city ? Clinic.districts_by_slug(params[:city_slug]) : {}
    @district = params[:district].presence if @districts.key?(params[:district])
    @clinic_id = params[:clinic_id].presence

    @dentists = paginate(filtered_dentists)
    @total_dentists = filtered_dentists.count(:all)
    @cities = Clinic.cities_by_slug.sort_by(&:last)
    @specializations = Specialization.order(:name)
    @clinics = @city ? Clinic.approved.in_city_slug(params[:city_slug]).order(:name) : Clinic.approved.order(:name)

    @page = PageMetadata.build(heading: index_heading, description: index_description, canonical: canonical_url)
  end

  def show
    @dentist = DentistProfile.approved
                             .includes(:user, :specializations, clinic_memberships: :clinic)
                             .find(params[:id])
    # Approved only: a case is moderated content, and the status column existed
    # while the page showed everything.
    @cases = @dentist.dentist_cases.approved.order(completed_at: :desc, created_at: :desc)
    @memberships = @dentist.clinic_memberships.active.includes(:clinic, :work_schedules).order('clinics.name')
    @clinics = @memberships.map(&:clinic)
    @managed_clinics = current_user&.managed_clinics.to_a
    @reviews = @dentist.reviews.visible.includes(:author).recent_first.limit(20)
    @procedure_pages = procedure_pages_for(@cases)

    @page = PageMetadata.build(
      heading: show_heading,
      description: show_description,
      canonical: canonical_url
    )
  end

  private

  # A case names a procedure as free text. Where that matches a real service we
  # link to its landing page in the dentist's city — internal links a search
  # engine can follow, and a reader can act on.
  def procedure_pages_for(cases)
    city_slug = @clinics.first&.city_slug
    return {} if city_slug.blank?

    slugs = cases.map { |dentist_case| Slug.call(dentist_case.procedure_type) }.compact_blank.uniq
    return {} if slugs.empty?

    Service.where(slug: slugs).to_h do |service|
      [service.slug, city_service_procedures_path(city_slug:, service_slug: service.slug)]
    end
  end

  def filtered_dentists
    scope = DentistProfile.approved.includes(:user, :specializations, clinic_memberships: :clinic)
    scope = scope.in_city_slug(params[:city_slug]) if @city
    scope = scope.in_district_slug(@district) if @district
    scope = scope.with_specialization_slug(params[:specialization_slug]) if @specialization
    scope = scope.joins(:clinic_memberships).where(clinic_memberships: { clinic_id: @clinic_id }).distinct if @clinic_id
    scope = scope.search(@query) if @query
    scope.sorted_by(@sort)
  end

  # An address for a city or a specialization that does not exist must 404, not
  # render an empty list: an indexed soft 404 is worse than an error.
  def resolve_city
    return nil if params[:city_slug].blank?

    Clinic.cities_by_slug.fetch(params[:city_slug]) { raise ActiveRecord::RecordNotFound }
  end

  def resolve_specialization
    return nil if params[:specialization_slug].blank?

    Specialization.by_slug(params[:specialization_slug]).sole
  end

  def index_heading
    return "#{@specialization.name} в городе #{@city}" if @specialization && @city
    return "Стоматологи в городе #{@city}" if @city

    'Стоматологи'
  end

  def index_description
    if @specialization && @city
      "#{@specialization.name} в городе #{@city}: профили врачей, клиники, опыт и запись на приём."
    elsif @city
      "Стоматологи в городе #{@city}: профили, клиники, специализации и запись на приём."
    else
      'Каталог стоматологов: поиск по городу, специализации, клинике и процедуре.'
    end
  end

  def show_heading
    [@dentist.user.full_name, @dentist.specializations.first&.name].compact.join(', ')
  end

  def show_description
    parts = [@dentist.user.full_name]
    parts << @dentist.specializations.map(&:name).join(', ') if @dentist.specializations.any?
    parts << "опыт #{@dentist.years_of_experience} лет" if @dentist.years_of_experience
    parts << @clinics.map(&:name).join(', ') if @clinics.any?

    "#{parts.join(' · ')}. Запись на приём онлайн."
  end
end
