# frozen_string_literal: true

# Procedures: a directory for people who think in terms of the problem rather
# than the speciality, and a landing page per procedure and city — the highest
# intent pages the marketplace has.
class ProceduresController < ApplicationController
  include CanonicalCityPath
  include Paginated

  PROCEDURE_CASES = 4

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
    @sort = DentistProfile::SORTS.key?(params[:sort]) ? params[:sort] : nil
    @dentists = paginate(procedure_dentists)
    load_offers
    load_cases

    @page = PageMetadata.build(
      heading: t('procedures.show.meta_heading', service: @service.name, city: current_city_name),
      description: t('procedures.show.meta', service: @service.name.downcase, city: current_city_name),
      canonical: canonical_url
    )
  end

  private

  # One list of dentists, the way a patient asks the question: who does this,
  # where, for how much, and when. Prices belong to a clinic, so a dentist's
  # price for the procedure is the lowest one among the clinics they work at in
  # this city.
  def procedure_dentists
    ids = DentistProfile.approved.in_city_slug(current_city_slug).offering_service_slug(@service.slug).select(:id)
    scope = DentistProfile.where(id: ids)
                          .includes(:user, :specializations, clinic_memberships: %i[clinic work_schedules])

    return scope.sorted_by(@sort) unless @sort == 'price'

    # The listing's own price sort is the visit price. Here it is the price of
    # this procedure, which only a subquery per dentist knows.
    scope.order(Arel::Nodes::Grouping.new(procedure_price.arel).asc.nulls_last, updated_at: :desc)
  end

  # Built from Arel nodes rather than an SQL string, so nothing from the request
  # is ever interpolated into the ORDER BY.
  def procedure_price
    offered_here.joins(clinic: :clinic_memberships)
                .where(clinic_memberships: { status: :active })
                .where(ClinicMembership.arel_table[:dentist_profile_id].eq(DentistProfile.arel_table[:id]))
                .select(ClinicService.arel_table[:price_from].minimum)
  end

  # Before/after work for this procedure by dentists practising in the city —
  # the most persuasive thing a procedure page can show after the prices — and
  # how many published cases each dentist on the page has.
  def load_cases
    city_dentists = DentistProfile.approved.in_city_slug(current_city_slug).select(:id)
    @procedure_cases = DentistCase.approved.where(service: @service, dentist_profile_id: city_dentists)
                                  .includes(:service, dentist_profile: :user, photos: { image_attachment: :blob })
                                  .order(completed_at: :desc, created_at: :desc)
                                  .limit(PROCEDURE_CASES)
    @case_counts = DentistCase.approved.where(dentist_profile_id: @dentists.map(&:id)).group(:dentist_profile_id).count
  end

  def offered_here
    ClinicService.where(service: @service).joins(:clinic).merge(Clinic.approved.in_city_slug(current_city_slug))
  end

  # For each dentist on the page: the clinic where they do this procedure for
  # the least, its price, and the slots there. One query for the prices and one
  # board for the page, however many cards.
  def load_offers
    memberships = @dentists.flat_map { |dentist| dentist.clinic_memberships.select(&:active?) }
    prices = offered_here.where(clinic_id: memberships.map(&:clinic_id))
                         .group(:clinic_id)
                         .pluck(:clinic_id, Arel.sql('MIN(clinic_services.price_from)'),
                                Arel.sql('MAX(clinic_services.price_to)'))
                         .to_h { |clinic_id, from, to| [clinic_id, { from:, to: }] }

    @offers = memberships.select { |membership| prices.key?(membership.clinic_id) }
                         .group_by(&:dentist_profile_id)
                         .transform_values { |offered| cheapest_offer(offered, prices) }
    @board = Appointments::Services::SlotBoard.new(@offers.values.pluck(:membership))
  end

  def cheapest_offer(memberships, prices)
    membership = memberships.min_by { |candidate| prices.dig(candidate.clinic_id, :from) || BigDecimal::INFINITY }

    { membership:, **prices.fetch(membership.clinic_id) }
  end
end
