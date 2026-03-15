# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicServices
      class Type < ::Types::BaseObject
        graphql_name 'ClinicService'

        field :id, ID, null: false
        field :price_from, Float, null: true
        field :price_to, Float, null: true
        field :notes, String, null: true
        field :service, ::Clinics::GQL::Services::Type, null: false
        field :service_variant, ::Clinics::GQL::ServiceVariants::Type, null: true
      end
    end
  end
end
