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

      # `distance_km`: from the patient's point to the card's clinic, when they
      # said where they are and the clinic has coordinates.
      Card = Data.define(:dentist, :membership, :price_from, :price_to, :case_count, :slots, :distance_km, :price_note)

      attr_reader :page

      # `date`: only dentists with a free time that day. `district_slug` and
      # `clinic_id` narrow by where they work. `near` (a GeoPoint) puts the
      # nearest first and the distance on every card. `quick`: the chips over
      # the list (QuickFilters).
      def initialize(city_slug:, query: nil, specialization_slug: nil, service_slug: nil, sort: nil, page: 1,
        district_slug: nil, clinic_id: nil, date: nil, near: nil, quick: {})
        @city_slug = city_slug.to_s.downcase
        @query = query.presence
        @specialization_slug = specialization_slug.presence
        @service = Service.by_slug(service_slug).first if service_slug.present?
        @near = near
        @sort = DentistProfile::SORTS.key?(sort) || (sort == 'distance' && near) ? sort : nil
        @sort = 'distance' if near && @sort.nil?
        @page = [page.to_i, 1].max
        @district_slug = district_slug.presence
        @clinic_id = clinic_id.presence
        @date = date
        @quick = QuickFilters.new(city_slug: @city_slug, service: @service, **quick)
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
          with_query: query.present?, near: near.present?, sort:, page: }
      end

      # Prices across the whole result, not just this page (PriceSummary).
      def price_summary = @price_summary ||= PriceSummary.for(scope.select(:id), city_slug:, service:)

      # Before/after photos for this page's cards (CaseThumbs).
      def case_thumbs = @case_thumbs ||= CaseThumbs.for(cards.map { |card| card.dentist.id })

      # The board the cards' free times came from, for the site's slot strip.
      def board = cards && @board

      private

      attr_reader :city_slug, :query, :specialization_slug, :service, :sort, :district_slug, :clinic_id, :date, :near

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
        @quick.apply(ids).select(:id)
      end

      # Exact, not "works on that weekday": a day whose every half hour is taken
      # must not be offered. Two queries over the dentists the other filters let
      # through.
      def free_on(day, scope)
        memberships = ClinicMembership.listed.where(dentist_profile_id: scope.select(:id)).includes(:work_schedules, clinic: :opening_hours)
        Appointments::Services::SlotBoard.new(memberships, dates: [day], service:).dentist_profile_ids_with_slots
      end

      def ordered
        return scope.order(procedure_offers.price_order, updated_at: :desc) if sort == 'price' && service
        return scope.order(nearby.order, updated_at: :desc) if sort == 'distance'

        scope.sorted_by(sort)
      end

      def build_cards
        dentists = page_of_dentists
        offers = service ? procedure_offers.for(dentists) : {}
        memberships = dentists.to_h do |dentist|
          [dentist.id, offers.dig(dentist.id, :membership) || nearby&.nearest(city_memberships(dentist)) || home_membership(dentist)]
        end
        # Filtered to a date, the cards start on it: that is the day asked about.
        @board = Appointments::Services::SlotBoard.new(memberships.values.compact, from: date, service:)
        counts = DentistCase.published_counts(dentists)

        dentists.map { |dentist| card_for(dentist, memberships[dentist.id], offers[dentist.id], @board, counts) }
      end

      def page_of_dentists
        ordered.includes(:user, :specializations, { photo_attachment: :blob },
                         clinic_memberships: [:work_schedules, { clinic: [:opening_hours, { logo_attachment: :blob }] }])
               .limit(PER_PAGE).offset((page - 1) * PER_PAGE).to_a
      end

      # The price on a card belongs to the clinic the card names. The cached
      # `consultation_price_from` is the cheapest across every city, so a
      # dentist who also works in Astana showed the Astana price on an Almaty
      # card next to an Almaty clinic that charges more.
      def card_for(dentist, membership, offer, board, counts)
        Card.new(dentist:, membership:, case_count: counts.fetch(dentist.id, 0),
                 price_from: service ? offer&.dig(:from) : membership&.consultation_price,
                 price_to: offer&.dig(:to), price_note: offer&.dig(:note),
                 slots: membership ? slots(board, membership) : [],
                 distance_km: membership && nearby&.distance_km(membership.clinic))
      end

      def nearby
        @nearby ||= near && Nearby.new(point: near, city_slug:)
      end

      def procedure_offers
        @procedure_offers ||= ProcedureOffers.new(service:, city_slug:)
      end

      def city_memberships(dentist)
        dentist.clinic_memberships.select { |membership| membership.listed? && membership.clinic.city_slug == city_slug }
      end

      def home_membership(dentist)
        city_memberships(dentist).min_by(&:created_at)
      end

      def slots(board, membership)
        board.slots_for(membership).first(SLOT_DAYS).map { |date, times| [date, times.first(SLOTS_PER_DAY)] }
      end
    end
  end
end
