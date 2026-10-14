# frozen_string_literal: true

module Dentists
  module GQL
    module Cards
      # The clinic a card names: where the free times are.
      class CardClinicType < ::Types::BaseObject
        graphql_name 'CardClinic'

        field :id, ID, null: false
        field :name, String, null: false
        field :address, String, null: false
        field :district, String
        field :latitude, Float
        field :longitude, Float
        field :city_slug, String, null: false

        def latitude = object.latitude&.to_f
        def longitude = object.longitude&.to_f
      end
    end
  end
end
