# frozen_string_literal: true

module Avo
  module Filters
    # "Статус" above every list that has one. The resource names its model, and
    # the choices are that model's own statuses in Russian.
    class Status < Avo::Filters::SelectFilter
      self.name = 'Статус'

      def apply(_request, query, value)
        value.present? ? query.where(status: value) : query
      end

      def options
        Avo::Labels.labels(arguments.fetch(:model), :status)
      end
    end
  end
end
