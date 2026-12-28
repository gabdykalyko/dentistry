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

        def name = object.title(context[:locale])
        def category = context[:locale] == 'kk' ? I18n.with_locale(:kk) { object.category_title } : object.category
      end
    end
  end
end
