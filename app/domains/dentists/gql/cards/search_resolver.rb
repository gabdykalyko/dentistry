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

        def resolve(**arguments)
          listing = Services::Listing.new(**arguments)
          AnalyticsEvent.track(:search, source: 'app', **listing.search_summary)
          listing
        end
      end
    end
  end
end
