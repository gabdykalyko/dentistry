# frozen_string_literal: true

# Procedures: a directory for people who think in terms of the problem rather
# than the speciality, and a landing page per procedure and city — the highest
# intent pages the marketplace has.
class ProceduresController < ApplicationController
  include CanonicalCityPath
  include Paginated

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
    @dentists = paginate(
      DentistProfile.approved
                    .includes(:user, :specializations, clinic_memberships: :clinic)
                    .offering_service_slug(params[:service_slug])
                    .in_city_slug(current_city_slug)
    )
    @clinic_services = clinic_services_for_city

    @page = PageMetadata.build(
      heading: t('procedures.show.meta_heading', service: @service.name, city: current_city_name),
      description: t('procedures.show.meta', service: @service.name.downcase, city: current_city_name),
      canonical: canonical_url
    )
  end

  private

  def clinic_services_for_city
    ClinicService.joins(:clinic, :service)
                 .merge(Clinic.approved.in_city_slug(current_city_slug))
                 .where(services: { slug: params[:service_slug] })
                 .includes(:clinic, :service, :service_variant)
                 .order('clinics.name')
  end
end
