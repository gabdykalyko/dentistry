# frozen_string_literal: true

# Clinic listings and profiles: the other half of the discovery surface, for
# people who trust an organisation before they trust a name.
class ClinicsController < ApplicationController
  include CanonicalCityPath
  include Paginated

  def index
    @query = params[:query].presence
    @districts = Clinic.districts_by_slug(current_city_slug)
    @district = params[:district].presence if @districts.key?(params[:district])
    @open_now = params[:open_now].present?

    @clinics = paginate(filtered_clinics)

    @page = PageMetadata.build(
      heading: index_heading,
      description: t('clinics.index.meta', city: current_city_name),
      canonical: canonical_url
    )
  end

  def show
    @clinic = Clinic.approved
                    .includes(:clinic_branches, :opening_hours, clinic_services: %i[service service_variant])
                    .find(params.expect(:id))
    load_dentists
    @price_groups = price_groups
    @can_request_membership = current_user&.dentist_profile.present?
    @reviews = @clinic.reviews.visible.includes(:author).recent_first.limit(20)

    @page = PageMetadata.build(
      heading: t('clinics.show.meta_heading', clinic: @clinic.name, city: @clinic.city),
      description: show_description,
      canonical: canonical_url,
      image: helpers.clinic_share_image_url(@clinic)
    )
  end

  private

  # [[category, price rows]] in the catalogue's order: a clinic can price eighty
  # variants, which a flat list cannot be read as.
  def price_groups
    rows = @clinic.clinic_services.sort_by do |row|
      [row.service.position, row.service.name, row.service_variant&.position.to_i]
    end
    by_category = rows.group_by { |row| row.service.category }
    by_category.sort_by { |category, _| Service::CATEGORIES.keys.index(category) || Service::CATEGORIES.size }
  end

  # The clinic's dentists, and each one's next free times here for booking from
  # the clinic's page: one board for all of them, two queries.
  def load_dentists
    @memberships = @clinic.clinic_memberships.active.where(dentist_profile: DentistProfile.approved)
                          .includes(:work_schedules, clinic: :opening_hours, dentist_profile: [:user, :specializations, :clinic_memberships,
                                                                                               { photo_attachment: :blob }]).to_a
    @dentists = @memberships.map(&:dentist_profile)
    @board = Appointments::Services::SlotBoard.new(@memberships)
  end

  def filtered_clinics
    scope = Clinic.approved.in_city_slug(current_city_slug)
                  .includes(:clinic_branches, :opening_hours, logo_attachment: :blob).order(:name)
    scope = scope.in_district_slug(@district) if @district
    scope = scope.open_at(Time.current) if @open_now
    return scope if @query.blank?

    pattern = "%#{Clinic.sanitize_sql_like(@query)}%"
    scope.where('clinics.name ILIKE :q OR clinics.description ILIKE :q OR clinics.address ILIKE :q', q: pattern)
  end

  def index_heading
    return t('clinics.index.meta_heading', city: current_city_name) unless @total_count.to_i.positive?

    t('seo.clinics.title', city: current_city_name, clinics: t('seo.clinics_count', count: @total_count))
  end

  def rating_summary
    t('seo.clinic.rating', rating: @clinic.rating_average.to_f.round(1),
                           reviews: t('seo.reviews_count', count: @clinic.reviews_count))
  end

  def show_description
    services = @price_groups.flat_map(&:last).map { |row| row.service.title }.uniq.first(5)
    parts = ["#{@clinic.name}, #{@clinic.city}, #{@clinic.address}"]
    parts << rating_summary if @clinic.reviews_count.to_i.positive?
    parts << t('clinics.show.meta_services', services: services.join(', ')) if services.any?
    parts << t('clinics.show.meta_dentists', count: @dentists.size) if @dentists.any?

    t('clinics.show.meta', summary: parts.join('. '))
  end
end
