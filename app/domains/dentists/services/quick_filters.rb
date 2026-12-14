# frozen_string_literal: true

module Dentists
  module Services
    # The chips over a dentist list ("До 10 000 ₸", "Рейтинг 4.5+", "Есть
    # работы «до/после»", "Детский приём"), as a narrowing of the Listing's
    # dentist ids. Only known values get through, so a hand-edited address
    # cannot ask for a price cap of minus one or a rating of eleven.
    class QuickFilters
      PRICE_CAPS = [10_000].freeze
      RATINGS = [4.5].freeze
      # "Детский приём": a paediatric dentist, or any dentist who says on their
      # profile that they see children.
      KIDS_SPECIALIZATION = 'detskiy-stomatolog'

      # The filters a request asked for, validated: { price_max:, rating_min:,
      # with_cases:, kids: }, with the ones not asked for left out.
      def self.from_params(params)
        {
          price_max: (params[:price_max].to_i if PRICE_CAPS.include?(params[:price_max].to_i)),
          rating_min: (params[:rating_min].to_f if RATINGS.include?(params[:rating_min].to_f)),
          with_cases: params[:with_cases] == '1',
          kids: params[:kids] == '1'
        }.compact_blank
      end

      # `price_max`: the visit (or, with a service, the procedure) costs no more
      # at an approved clinic in this city.
      def initialize(city_slug:, service: nil, price_max: nil, rating_min: nil, with_cases: false, kids: false)
        @city_slug = city_slug
        @service = service
        @price_max = price_max.to_i.positive? ? price_max.to_i : nil
        @rating_min = rating_min.to_f.positive? ? rating_min.to_f : nil
        @with_cases = with_cases
        @kids = kids
      end

      def apply(ids)
        ids = ids.where(id: within_price.select(:dentist_profile_id)) if price_max
        ids = ids.where(dentist_profiles: { rating_average: rating_min.. }).where('dentist_profiles.reviews_count > 0') if rating_min
        ids = ids.where(id: DentistCase.approved.select(:dentist_profile_id)) if with_cases
        ids = ids.where(id: self.class.seeing_children.select(:id)) if kids
        ids
      end

      def self.seeing_children
        DentistProfile.where(accepts_children: true)
                      .or(DentistProfile.where(id: DentistProfile.with_specialization_slug(KIDS_SPECIALIZATION).select(:id)))
      end

      private

      attr_reader :city_slug, :service, :price_max, :rating_min, :with_cases, :kids

      def within_price
        clinics = Clinic.approved.in_city_slug(city_slug)
        memberships = ClinicMembership.active.joins(:clinic).merge(clinics)
        return memberships.where(consultation_price: ..price_max) unless service

        memberships.where(clinic_id: ClinicService.where(service:, price_from: ..price_max).select(:clinic_id))
      end
    end
  end
end
