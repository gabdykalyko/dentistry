# frozen_string_literal: true

# Distances and map links on the listing cards.
module MapsHelper
  # "650 м от вас", "1,2 км от вас", "12 км от вас".
  def distance_from_you(kilometres)
    return if kilometres.nil?
    return t('slots.distance_m', distance: ((kilometres * 1000) / 50.0).round * 50) if kilometres < 1

    distance = kilometres < 10 ? number_with_precision(kilometres, precision: 1, separator: ',') : kilometres.round
    t('slots.distance_km', distance:)
  end

  # The clinic in 2GIS, which is where people in Almaty already look things
  # up. A search by name and address finds the building with its card; the
  # coordinates, when we have them, centre the map on it (2GIS takes
  # longitude first).
  def clinic_map_url(clinic)
    query = ERB::Util.url_encode([clinic.name, clinic.address].compact_blank.join(', '))
    url = "https://2gis.kz/#{clinic.city_slug}/search/#{query}"
    clinic.located? ? "#{url}?m=#{clinic.longitude.to_f}%2C#{clinic.latitude.to_f}%2F17" : url
  end
end
