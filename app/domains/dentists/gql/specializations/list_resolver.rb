# frozen_string_literal: true

module Dentists
  module GQL
    module Specializations
      class ListResolver < ::BaseResolver
        type [GQL::Specializations::Type], null: false

        def resolve
          Specialization.all
        end
      end
    end
  end
end
