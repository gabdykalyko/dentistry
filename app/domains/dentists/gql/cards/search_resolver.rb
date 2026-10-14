# frozen_string_literal: true

module Dentists
  module GQL
    module Cards
      # The app's search: a page of cards in a city, by text, speciality or
      # procedure. Public, like the site's lists.
      class SearchResolver < ::BaseResolver
        type PageType, null: false

        argument :city_slug, String, required: true
        argument :query, String, required: false
        argument :specialization_slug, String, required: false
        argument :service_slug, String, required: false
        argument :sort, String, required: false, description: 'rating, price or experience'
        argument :page, Integer, required: false
        argument :near_latitude, Float, required: false,
                                        description: 'With nearLongitude: sort by distance and give each card one.'
        argument :near_longitude, Float, required: false

        def resolve(near_latitude: nil, near_longitude: nil, **arguments)
          near = GeoPoint.parse("#{near_latitude},#{near_longitude}") if near_latitude && near_longitude
          listing = Services::Listing.new(**arguments, near:)
          AnalyticsEvent.track(:search, source: 'app', **listing.search_summary)
          listing
        end
      end
    end
  end
end
