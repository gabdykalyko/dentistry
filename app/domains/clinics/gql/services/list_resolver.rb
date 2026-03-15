# frozen_string_literal: true

module Clinics
  module GQL
    module Services
      class ListResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          Service.includes(:service_variants).order(:category, :name)
        end
      end
    end
  end
end
