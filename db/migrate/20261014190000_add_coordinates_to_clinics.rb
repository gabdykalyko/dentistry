# frozen_string_literal: true

# Where the clinic stands, for "Рядом", the distance on a card and the map.
# Plain decimals and a great-circle formula in SQL (GeoPoint): a few dozen
# clinics in one city do not need PostGIS. Empty until someone fills it in;
# a clinic without coordinates simply sorts last and has no distance.
class AddCoordinatesToClinics < ActiveRecord::Migration[8.1]
  def change
    add_column :clinics, :latitude, :decimal, precision: 9, scale: 6
    add_column :clinics, :longitude, :decimal, precision: 9, scale: 6
  end
end
