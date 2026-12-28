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

      # { dentist_profile_id => { membership:, from:, to:, note: } } for a page of
      # dentists, in one query.
      def for(dentists)
        memberships = dentists.flat_map { |dentist| dentist.clinic_memberships.select(&:active?) }
        prices = clinic_prices(memberships.map(&:clinic_id))

        memberships.select { |membership| prices.key?(membership.clinic_id) }
                   .group_by(&:dentist_profile_id)
                   .transform_values { |offered| cheapest(offered, prices) }
      end

      # What the procedure costs across the city's approved clinics, for the
      # guide at the top of the procedure page: the cheapest "from", the
      # dearest "to" (or "from" where a clinic gave only one figure) and how
      # many clinics that covers, counting clinics where somebody does it. Nil
      # when none has a price, so the page says nothing rather than show an
      # invented range.
      # `by_clinic`: the page lists clinics, so no dentist has to do it.
      def city_range(by_clinic: false)
        offered = by_clinic ? offered_here : offered_here.where(clinic_id: clinics_doing_it)
        from, to, clinics = offered.where.not(price_from: nil).pick(
          Arel.sql('MIN(clinic_services.price_from)'),
          Arel.sql('MAX(COALESCE(clinic_services.price_to, clinic_services.price_from))'),
          Arel.sql('COUNT(DISTINCT clinic_services.clinic_id)')
        )
        { from:, to:, clinics: } if from
      end

      # [[clinic, its price rows]] for a procedure that is listed by clinic,
      # the cheapest first.
      def by_clinic
        rows = offered_here.includes(:service_variant, clinic: { logo_attachment: :blob }).to_a
        rows.group_by(&:clinic).sort_by { |clinic, prices| [prices.filter_map(&:price_from).min || BigDecimal::INFINITY, clinic.name] }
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

      def clinics_doing_it
        doers = DentistProfile.approved.where(id: DentistService.where(service:).select(:dentist_profile_id))
        ClinicMembership.active.where(dentist_profile_id: doers.select(:id)).select(:clinic_id)
      end

      def offered_here
        ClinicService.where(service:).joins(:clinic).merge(Clinic.approved.in_city_slug(city_slug))
      end

      # The note is the one beside the lowest price, the figure a card shows.
      def clinic_prices(clinic_ids)
        offered_here.where(clinic_id: clinic_ids).to_a.group_by(&:clinic_id).transform_values do |rows|
          cheapest = rows.min_by { |row| row.price_from || BigDecimal::INFINITY }
          { from: cheapest.price_from, to: rows.filter_map(&:price_to).max, note: cheapest.notes }
        end
      end

      def cheapest(memberships, prices)
        membership = memberships.min_by { |candidate| prices.dig(candidate.clinic_id, :from) || BigDecimal::INFINITY }
        { membership:, **prices.fetch(membership.clinic_id) }
      end
    end
  end
end
