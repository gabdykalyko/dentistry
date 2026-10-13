# frozen_string_literal: true

module Dentists
  module GQL
    module Overviews
      class TagCountType < ::Types::BaseObject
        graphql_name 'ReviewTagCount'

        field :tag, String, null: false, description: 'One of Review::TAGS; the client translates it.'
        field :count, Integer, null: false

        def tag = object.first
        def count = object.last
      end
    end
  end
end
