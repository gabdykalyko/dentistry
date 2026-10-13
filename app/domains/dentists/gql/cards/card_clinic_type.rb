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
      end
    end
  end
end
