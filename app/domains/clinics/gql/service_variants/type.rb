# frozen_string_literal: true

module Clinics
  module GQL
    module ServiceVariants
      class Type < ::Types::BaseObject
        graphql_name 'ServiceVariant'

        field :id, ID, null: false
        field :name, String, null: false
        field :description, String, null: true
        field :position, Integer, null: false
      end
    end
  end
end
