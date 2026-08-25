# frozen_string_literal: true

# Procedures: a directory for people who think in terms of the problem rather
# than the speciality, and a landing page per procedure and city — the highest
# intent pages the marketplace has.
class ProceduresController < ApplicationController
  include CanonicalCityPath
  include Paginated

  def index
    @city = resolve_city
    @cities = Clinic.cities_by_slug.sort_by(&:last)
    @grouped_services = Service.order(:category, :name).group_by(&:category)

    @page = PageMetadata.build(
      heading: @city ? "Стоматологические процедуры в городе #{@city} — цены" : 'Стоматологические процедуры и цены',
      description: index_description,
      canonical: canonical_url
    )
  end

  def show
    @city = resolve_city
    @service = Service.by_slug(params[:service_slug]).sole
    @dentists = DentistProfile.approved
                              .includes(:user, :specializations, clinic_memberships: :clinic)
                              .offering_service_slug(params[:service_slug])
    @dentists = @dentists.in_city_slug(params[:city_slug]) if @city
    @total_dentists = @dentists.count(:all)
    @dentists = paginate(@dentists)
    @clinic_services = clinic_services_for_city

    @page = PageMetadata.build(
      heading: "#{@service.name} в городе #{@city} — цены и врачи",
      description: "Где сделать #{@service.name.downcase} в городе #{@city}: клиники, цены и врачи. Запись онлайн.",
      canonical: canonical_url
    )
  end

  private

  def clinic_services_for_city
    ClinicService.joins(:clinic, :service)
                 .merge(Clinic.approved.in_city_slug(params[:city_slug]))
                 .where(services: { slug: params[:service_slug] })
                 .includes(:clinic, :service, :service_variant)
                 .order('clinics.name')
  end

  def resolve_city
    return nil if params[:city_slug].blank?

    Clinic.cities_by_slug.fetch(params[:city_slug]) { raise ActiveRecord::RecordNotFound }
  end

  def index_description
    if @city
      "Стоматологические процедуры в городе #{@city}: категории, клиники и цены."
    else
      'Каталог стоматологических процедур по категориям: что это, где сделать и сколько стоит.'
    end
  end
end
