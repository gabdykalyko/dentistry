# frozen_string_literal: true

module Dentists
  module Services
    # "Рядом" for a list of dentists: how to order them by distance from a
    # point, and which of a dentist's clinics to show. A dentist is as near as
    # their nearest active clinic in the city; clinics without coordinates do
    # not count, and a dentist with none of them sorts last.
    class Nearby
      def initialize(point:, city_slug:)
        @point = point
        @city_slug = city_slug
      end

      def order
        fragment, *binds = point.distance_sql('near_clinics')
        sql = <<~SQL.squish
          (SELECT MIN(#{fragment})
           FROM clinic_memberships near_memberships
           JOIN clinics near_clinics ON near_clinics.id = near_memberships.clinic_id
           WHERE near_memberships.dentist_profile_id = dentist_profiles.id
             AND near_memberships.status = 'active'
             AND near_clinics.city_slug = ?
             AND near_clinics.latitude IS NOT NULL AND near_clinics.longitude IS NOT NULL) ASC NULLS LAST
        SQL
        Arel.sql(ActiveRecord::Base.sanitize_sql_array([sql, *binds, city_slug]))
      end

      # The nearest located clinic among the ones given, or nil.
      def nearest(memberships)
        memberships.select { |membership| membership.clinic.located? }.min_by { |membership| distance_km(membership.clinic) }
      end

      def distance_km(clinic)
        point.distance_km_to(clinic.latitude, clinic.longitude)
      end

      private

      attr_reader :point, :city_slug
    end
  end
end
