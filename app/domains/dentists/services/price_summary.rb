# frozen_string_literal: true

module Dentists
  module Services
    # What a list says about prices above its cards: the cheapest, the dearest
    # and the mean across everyone the filters let through, not just the page —
    # what a patient needs to judge whether a card's "от 9 000" is cheap.
    # The visit at each clinic in the city, or, with a service, that procedure
    # at the clinics the dentists work at. Nil when nobody has a price yet.
    class PriceSummary
      Result = Data.define(:from, :to, :average, :count)

      def self.for(dentist_ids, city_slug:, service: nil)
        new(dentist_ids, city_slug:, service:).call
      end

      def initialize(dentist_ids, city_slug:, service:)
        @dentist_ids = dentist_ids
        @city_slug = city_slug
        @service = service
      end

      def call
        from, to, average, count = rows.pick(Arel.sql('MIN(price_from)'), Arel.sql('MAX(price_to)'),
                                             Arel.sql('AVG(price_from)'), Arel.sql('COUNT(*)'))
        Result.new(from:, to:, average: average&.round(-2), count:) if count.to_i.positive?
      end

      private

      attr_reader :dentist_ids, :city_slug, :service

      def clinics
        Clinic.approved.in_city_slug(city_slug)
      end

      def rows
        service ? procedure_rows : visit_rows
      end

      def visit_rows
        prices = ClinicMembership.active.priced.joins(:clinic).merge(clinics).where(dentist_profile_id: dentist_ids)
                                 .select('clinic_memberships.consultation_price AS price_from',
                                         'clinic_memberships.consultation_price AS price_to')
        ClinicMembership.from(prices, :prices)
      end

      def procedure_rows
        clinic_ids = ClinicMembership.active.where(dentist_profile_id: dentist_ids).select(:clinic_id)
        prices = ClinicService.where(service:, clinic_id: clinic_ids).where.not(price_from: nil)
                              .joins(:clinic).merge(clinics)
                              .select('clinic_services.price_from AS price_from',
                                      'COALESCE(clinic_services.price_to, clinic_services.price_from) AS price_to')
        ClinicService.from(prices, :prices)
      end
    end
  end
end
