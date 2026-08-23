# frozen_string_literal: true

module Clinics
  module GQL
    module Services
      class Type < ::Types::BaseObject
        graphql_name 'Service'

        field :id, ID, null: false
        field :name, String, null: false
        field :slug, String, null: false
        field :category, String, null: false
        field :description, String, null: true
        field :service_variants, [::Clinics::GQL::ServiceVariants::Type], null: false
      end
    end
  end
end
