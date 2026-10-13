# frozen_string_literal: true

module Clinics
  module GQL
    module Cities
      class Type < ::Types::BaseObject
        graphql_name 'City'

        field :slug, String, null: false
        field :name, String, null: false
      end
    end
  end
end
