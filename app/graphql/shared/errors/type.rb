# frozen_string_literal: true

module Shared
  module Errors
    class Type < Types::BaseObject
      graphql_name 'MutationError'

      field :code, String, null: false
      field :field, String, null: true
      field :message, String, null: true
      field :meta, GraphQL::Types::JSON, null: true
    end
  end
end
