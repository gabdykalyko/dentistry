# frozen_string_literal: true

# A point on the map: a clinic's place, or where a patient says they are.
#
# A patient's point arrives in the address (`?near=43.238,76.945`) and is
# rounded to three decimals — about a hundred metres — before anything else
# touches it, so neither the logs nor the links carry where someone actually
# stands. It is used to sort and is never stored.
class GeoPoint < Data.define(:latitude, :longitude)
  EARTH_RADIUS_KM = 6371.0
  PRECISION = 3

  # "43.238,76.945" → a point, or nil for anything that is not one.
  def self.parse(value)
    latitude, longitude = value.to_s.split(',', 2).map { |part| Float(part.strip, exception: false) }
    return nil unless latitude&.between?(-90, 90) && longitude&.between?(-180, 180)

    new(latitude: latitude.round(PRECISION), longitude: longitude.round(PRECISION))
  end

  def to_param = "#{latitude},#{longitude}"

  # Great-circle distance in kilometres. Straight line, not the road — the
  # card says "км от вас", not "минут езды".
  def distance_km_to(other_latitude, other_longitude)
    return nil if other_latitude.nil? || other_longitude.nil?

    2 * EARTH_RADIUS_KM * Math.asin(Math.sqrt(haversine(other_latitude.to_f, other_longitude.to_f)))
  end

  # The same distance in SQL over `table`'s latitude and longitude columns, as
  # a fragment with placeholders and its values, for sanitize_sql_array.
  # `table` is an alias the caller writes, never input.
  def distance_sql(table)
    ["(2 * #{EARTH_RADIUS_KM} * ASIN(SQRT(POWER(SIN(RADIANS(#{table}.latitude - ?) / 2), 2) + " \
     "COS(RADIANS(?)) * COS(RADIANS(#{table}.latitude)) * POWER(SIN(RADIANS(#{table}.longitude - ?) / 2), 2))))",
     latitude, latitude, longitude]
  end

  private

  def haversine(other_latitude, other_longitude)
    d_lat = radians(other_latitude - latitude)
    d_lng = radians(other_longitude - longitude)
    (Math.sin(d_lat / 2)**2) + (Math.cos(radians(latitude)) * Math.cos(radians(other_latitude)) * (Math.sin(d_lng / 2)**2))
  end

  def radians(degrees) = degrees * Math::PI / 180
end
