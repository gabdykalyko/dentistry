# frozen_string_literal: true

module Dentists
  module GQL
    module Overviews
      # The dentist's own case, with its moderation status. Private: pending and
      # rejected cases are nobody else's business.
      class CaseType < ::Types::BaseObject
        graphql_name 'OwnCase'

        field :id, ID, null: false
        field :title, String, null: false
        field :status, String, null: false
        field :procedure_name, String
        field :photos_count, Integer, null: false
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false

        def procedure_name = object.procedure_name(context[:locale])
        def photos_count = object.photos.size
      end
    end
  end
end
