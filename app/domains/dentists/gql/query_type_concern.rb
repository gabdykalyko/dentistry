# frozen_string_literal: true

module Dentists
  module GQL
    module QueryTypeConcern
      extend ActiveSupport::Concern

      included do
        field :specializations, [Dentists::GQL::Specializations::Type], null: false,
                                                                        description: 'Returns all specializations'

        def specializations
          Specialization.all
        end
      end
    end
  end
end
