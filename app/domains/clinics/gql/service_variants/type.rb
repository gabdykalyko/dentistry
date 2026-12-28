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

        # Empty for the standard variant of a procedure priced in one way.
        def name = object.label(context[:locale]).to_s
      end
    end
  end
end
