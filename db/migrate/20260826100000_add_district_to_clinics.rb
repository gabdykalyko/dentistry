# frozen_string_literal: true

class AddDistrictToClinics < ActiveRecord::Migration[8.1]
  def change
    # A district is a refinement, not a page: it lives in the query string, so
    # the slug exists to keep Cyrillic out of URLs, not to build addresses from.
    add_column :clinics, :district, :string
    add_column :clinics, :district_slug, :string

    add_index :clinics, %i[city_slug district_slug]
  end
end
