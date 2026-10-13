# frozen_string_literal: true

module Dentists
  module GQL
    module Overviews
      # A review as its subject sees it: the author's first name only, as on the
      # public profile.
      class ReviewType < ::Types::BaseObject
        graphql_name 'ReceivedReview'

        field :id, ID, null: false
        field :rating, Integer, null: false
        field :body, String
        field :tags, [String], null: false
        field :author_name, String, null: false
        field :created_at, GraphQL::Types::ISO8601DateTime, null: false

        def author_name = object.author.first_name
      end
    end
  end
end
