# frozen_string_literal: true

module Dentists
  module GQL
    module Cards
      class PageType < ::Types::BaseObject
        graphql_name 'DentistCardPage'

        field :cards, [Type], null: false
        field :total_count, Integer, null: false
        field :page, Integer, null: false
        field :total_pages, Integer, null: false
      end
    end
  end
end
