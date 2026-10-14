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
    # The site's dentist and procedure lists use it too, so the app and the web
    # cannot drift apart on who is listed, at what price, or when they are free.
    class Listing
      PER_PAGE = 20
      SLOT_DAYS = 3
      SLOTS_PER_DAY = 4

      Card = Data.define(:dentist, :membership, :price_from, :price_to, :case_count, :slots)

      attr_reader :page

      # `date`: only dentists with a free time that day. `district_slug` and
      # `clinic_id` narrow by where they work.
      def initialize(city_slug:, query: nil, specialization_slug: nil, service_slug: nil, sort: nil, page: 1,
        district_slug: nil, clinic_id: nil, date: nil)
        @city_slug = city_slug.to_s.downcase
        @query = query.presence
        @specialization_slug = specialization_slug.presence
        @service = Service.by_slug(service_slug).first if service_slug.present?
        @sort = DentistProfile::SORTS.key?(sort) ? sort : nil
        @page = [page.to_i, 1].max
        @district_slug = district_slug.presence
        @clinic_id = clinic_id.presence
        @date = date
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

      # What was asked for, as the funnel's `search` event records it
      # (AnalyticsEvent): categories and whether there was text, never the text.
      def search_summary
        { city: city_slug, specialization: specialization_slug, service: service&.slug,
          with_query: query.present?, sort:, page: }
      end

      # The board the cards' free times came from, for the site's slot strip.
      def board
        cards
        @board
      end

      private

      attr_reader :city_slug, :query, :specialization_slug, :service, :sort, :district_slug, :clinic_id, :date

      def scope
        @scope ||= begin
          scope = DentistProfile.where(id: filtered_ids)
          date ? scope.where(id: free_on(date, scope)) : scope
        end
      end

      def filtered_ids
        ids = DentistProfile.approved.in_city_slug(city_slug)
        ids = ids.in_district_slug(district_slug) if district_slug
        ids = ids.joins(:clinic_memberships).where(clinic_memberships: { clinic_id: }) if clinic_id
        ids = ids.with_specialization_slug(specialization_slug) if specialization_slug
        ids = ids.offering_service_slug(service.slug) if service
        ids = ids.search(query) if query
        ids.select(:id)
      end

      # Exact, not "works on that weekday": a day whose every half hour is taken
      # must not be offered. Two queries over the dentists the other filters let
      # through.
      def free_on(day, scope)
        memberships = ClinicMembership.active.where(dentist_profile_id: scope.select(:id)).includes(:work_schedules)
        Appointments::Services::SlotBoard.new(memberships, dates: [day]).dentist_profile_ids_with_slots
      end

      def ordered
        return scope.order(procedure_offers.price_order, updated_at: :desc) if sort == 'price' && service

        scope.sorted_by(sort)
      end

      def build_cards
        dentists = page_of_dentists
        offers = service ? procedure_offers.for(dentists) : {}
        memberships = dentists.to_h { |dentist| [dentist.id, offers.dig(dentist.id, :membership) || home_membership(dentist)] }
        @board = Appointments::Services::SlotBoard.new(memberships.values.compact)
        counts = DentistCase.published_counts(dentists)

        dentists.map { |dentist| card_for(dentist, memberships[dentist.id], offers[dentist.id], @board, counts) }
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

      def procedure_offers
        @procedure_offers ||= ProcedureOffers.new(service:, city_slug:)
      end

      def home_membership(dentist)
        dentist.clinic_memberships.select { |membership| membership.active? && membership.clinic.city_slug == city_slug }
               .min_by(&:created_at)
      end

      def slots(board, membership)
        board.slots_for(membership).first(SLOT_DAYS).map { |date, times| [date, times.first(SLOTS_PER_DAY)] }
      end
    end
  end
end
