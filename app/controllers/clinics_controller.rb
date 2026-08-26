# frozen_string_literal: true

# Clinic listings and profiles: the other half of the discovery surface, for
# people who trust an organisation before they trust a name.
class ClinicsController < ApplicationController
  include CanonicalCityPath
  include Paginated

  def index
    @city = resolve_city
    @query = params[:query].presence
    @districts = @city ? Clinic.districts_by_slug(params[:city_slug]) : {}
    @district = params[:district].presence if @districts.key?(params[:district])
    @open_now = params[:open_now].present?

    @clinics = paginate(filtered_clinics)
    @total_clinics = filtered_clinics.count(:all)
    @cities = Clinic.cities_by_slug.sort_by(&:last)

    @page = PageMetadata.build(
      heading: @city ? "Стоматологические клиники в городе #{@city}" : 'Стоматологические клиники',
      description: index_description,
      canonical: canonical_url
    )
  end

  def show
    @clinic = Clinic.approved
                    .includes(:clinic_branches, :opening_hours, clinic_services: %i[service service_variant])
                    .find(params[:id])
    @dentists = @clinic.clinic_memberships.active.includes(dentist_profile: %i[user specializations])
                       .map(&:dentist_profile)
    @can_request_membership = current_user&.dentist_profile.present?
    @reviews = @clinic.reviews.visible.includes(:author).recent_first.limit(20)

    @page = PageMetadata.build(
      heading: "#{@clinic.name} — стоматология в городе #{@clinic.city}",
      description: show_description,
      canonical: canonical_url
    )
  end

  private

  def filtered_clinics
    scope = Clinic.approved.includes(:clinic_branches, :opening_hours).order(:city, :name)
    scope = scope.in_city_slug(params[:city_slug]) if @city
    scope = scope.in_district_slug(@district) if @district
    scope = scope.open_at(Time.current) if @open_now
    return scope if @query.blank?

    pattern = "%#{Clinic.sanitize_sql_like(@query)}%"
    scope.where('clinics.name ILIKE :q OR clinics.description ILIKE :q OR clinics.address ILIKE :q', q: pattern)
  end

  def resolve_city
    return nil if params[:city_slug].blank?

    Clinic.cities_by_slug.fetch(params[:city_slug]) { raise ActiveRecord::RecordNotFound }
  end

  def index_description
    if @city
      "Стоматологические клиники в городе #{@city}: адреса, услуги, цены и врачи."
    else
      'Каталог стоматологических клиник: города, адреса, услуги и цены.'
    end
  end

  def show_description
    services = @clinic.clinic_services.map { |clinic_service| clinic_service.service.name }.uniq.first(5)
    parts = ["#{@clinic.name}, #{@clinic.city}, #{@clinic.address}"]
    parts << "услуги: #{services.join(', ')}" if services.any?
    parts << "врачей: #{@dentists.size}" if @dentists.any?

    "#{parts.join('. ')}. Запись на приём онлайн."
  end
end
