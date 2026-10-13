# frozen_string_literal: true

module Dentists
  module Services
    # What a procedure costs with each dentist in a city. Prices belong to a
    # clinic, so a dentist's price is the cheapest among the clinics they work
    # at, and that clinic is the one a card names.
    class ProcedureOffers
      def initialize(service:, city_slug:)
        @service = service
        @city_slug = city_slug
      end

      # { dentist_profile_id => { membership:, from:, to: } } for a page of
      # dentists, in one query.
      def for(dentists)
        memberships = dentists.flat_map { |dentist| dentist.clinic_memberships.select(&:active?) }
        prices = clinic_prices(memberships.map(&:clinic_id))

        memberships.select { |membership| prices.key?(membership.clinic_id) }
                   .group_by(&:dentist_profile_id)
                   .transform_values { |offered| cheapest(offered, prices) }
      end

      # An ORDER BY on each dentist's cheapest price, built from Arel nodes so
      # nothing from a request is interpolated into SQL.
      def price_order
        price = offered_here.joins(clinic: :clinic_memberships)
                            .where(clinic_memberships: { status: :active })
                            .where(ClinicMembership.arel_table[:dentist_profile_id].eq(DentistProfile.arel_table[:id]))
                            .select(ClinicService.arel_table[:price_from].minimum)
        Arel::Nodes::Grouping.new(price.arel).asc.nulls_last
      end

      private

      attr_reader :service, :city_slug

      def offered_here
        ClinicService.where(service:).joins(:clinic).merge(Clinic.approved.in_city_slug(city_slug))
      end

      def clinic_prices(clinic_ids)
        offered_here.where(clinic_id: clinic_ids).group(:clinic_id)
                    .pluck(:clinic_id, Arel.sql('MIN(clinic_services.price_from)'), Arel.sql('MAX(clinic_services.price_to)'))
                    .to_h { |clinic_id, from, to| [clinic_id, { from:, to: }] }
      end

      def cheapest(memberships, prices)
        membership = memberships.min_by { |candidate| prices.dig(candidate.clinic_id, :from) || BigDecimal::INFINITY }
        { membership:, **prices.fetch(membership.clinic_id) }
      end
    end
  end
end
