# frozen_string_literal: true

module Dentists
  module Services
    # A page of dentist cards for the app's search: who, where, for how much,
    # how they are rated, and when they are free. The same rules as the site's
    # lists:
    # - with a procedure, the price is that procedure's at the dentist's
    #   cheapest clinic, and that clinic is the one the card names;
    # - free times come from SlotBoard, so a page costs a fixed number of
    #   queries however many cards it has.
    #
    # The web controllers still carry their own copy of this logic; moving them
    # onto this class is the next step for it, so the two cannot drift.
    class Listing
      PER_PAGE = 20
      SLOT_DAYS = 3
      SLOTS_PER_DAY = 4

      Card = Data.define(:dentist, :membership, :price_from, :price_to, :case_count, :slots)

      attr_reader :page

      def initialize(city_slug:, query: nil, specialization_slug: nil, service_slug: nil, sort: nil, page: 1)
        @city_slug = city_slug.to_s.downcase
        @query = query.presence
        @specialization_slug = specialization_slug.presence
        @service = Service.by_slug(service_slug).first if service_slug.present?
        @sort = DentistProfile::SORTS.key?(sort) ? sort : nil
        @page = [page.to_i, 1].max
      end

      def total_count
        @total_count ||= scope.count
      end

      def total_pages
        [(total_count.to_f / PER_PAGE).ceil, 1].max
      end

      def cards
        @cards ||= build_cards
      end

      private

      attr_reader :city_slug, :query, :specialization_slug, :service, :sort

      def scope
        ids = DentistProfile.approved.in_city_slug(city_slug)
        ids = ids.with_specialization_slug(specialization_slug) if specialization_slug
        ids = ids.offering_service_slug(service.slug) if service
        ids = ids.search(query) if query
        DentistProfile.where(id: ids.select(:id))
      end

      def ordered
        return scope.order(Arel::Nodes::Grouping.new(procedure_price.arel).asc.nulls_last, updated_at: :desc) if sort == 'price' && service

        scope.sorted_by(sort)
      end

      def build_cards
        dentists = page_of_dentists
        offers = service ? procedure_offers(dentists) : {}
        memberships = dentists.to_h { |dentist| [dentist.id, offers.dig(dentist.id, :membership) || home_membership(dentist)] }
        board = Appointments::Services::SlotBoard.new(memberships.values.compact)
        counts = DentistCase.published_counts(dentists)

        dentists.map { |dentist| card_for(dentist, memberships[dentist.id], offers[dentist.id], board, counts) }
      end

      def page_of_dentists
        ordered.includes(:user, :specializations, clinic_memberships: %i[clinic work_schedules])
               .limit(PER_PAGE).offset((page - 1) * PER_PAGE).to_a
      end

      def card_for(dentist, membership, offer, board, counts)
        Card.new(dentist:, membership:, case_count: counts.fetch(dentist.id, 0),
                 price_from: service ? offer&.dig(:from) : dentist.consultation_price_from,
                 price_to: offer&.dig(:to),
                 slots: membership ? slots(board, membership) : [])
      end

      def home_membership(dentist)
        dentist.clinic_memberships.select { |membership| membership.active? && membership.clinic.city_slug == city_slug }
               .min_by(&:created_at)
      end

      def slots(board, membership)
        board.slots_for(membership).first(SLOT_DAYS).map { |date, times| [date, times.first(SLOTS_PER_DAY)] }
      end

      def offered_here
        ClinicService.where(service:).joins(:clinic).merge(Clinic.approved.in_city_slug(city_slug))
      end

      def procedure_price
        offered_here.joins(clinic: :clinic_memberships)
                    .where(clinic_memberships: { status: :active })
                    .where(ClinicMembership.arel_table[:dentist_profile_id].eq(DentistProfile.arel_table[:id]))
                    .select(ClinicService.arel_table[:price_from].minimum)
      end

      # The cheapest clinic per dentist for the procedure, with its price.
      def procedure_offers(dentists)
        memberships = dentists.flat_map { |dentist| dentist.clinic_memberships.select(&:active?) }
        prices = clinic_prices(memberships.map(&:clinic_id))

        memberships.select { |membership| prices.key?(membership.clinic_id) }
                   .group_by(&:dentist_profile_id)
                   .transform_values { |offered| cheapest(offered, prices) }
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
