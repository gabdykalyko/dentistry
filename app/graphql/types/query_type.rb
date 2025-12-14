# frozen_string_literal: true

module Types
  class QueryType < Types::BaseObject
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

    field :current_user, Auth::UserType, null: true,
                                         description: 'Returns the currently authenticated user'

    def current_user
      context[:current_user]
    end

    field :specializations, [Dentists::SpecializationType], null: false,
                                                            description: 'Returns all specializations'

    def specializations
      Specialization.all
    end
  end
end
