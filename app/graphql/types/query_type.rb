# frozen_string_literal: true

# Load types in dependency order
require_relative '../../domains/clinics/gql/clinics/type'
require_relative '../../domains/dentists/gql/specializations/type'
require_relative '../../domains/dentists/gql/dentist_profiles/type'
require_relative '../../domains/auth/gql/users/type'
require_relative '../../domains/auth/gql/query_type_concern'
require_relative '../../domains/dentists/gql/query_type_concern'
require_relative '../../domains/clinics/gql/query_type_concern'

module Types
  class QueryType < Types::BaseObject
    include Auth::GQL::QueryTypeConcern
    include Dentists::GQL::QueryTypeConcern
    include Clinics::GQL::QueryTypeConcern

    field :node, Types::NodeType, null: true, description: 'Fetches an object given its ID.' do
      argument :id, ID, required: true, description: 'ID of the object.'
    end

    def node(id:)
      context.schema.object_from_id(id, context)
    end

    field :nodes, [Types::NodeType, { null: true }], null: true,
                                                     description: 'Fetches a list of objects given a list of IDs.' do
      argument :ids, [ID], required: true, description: 'IDs of the objects.'
    end

    def nodes(ids:)
      ids.map { |id| context.schema.object_from_id(id, context) }
    end
  end
end
