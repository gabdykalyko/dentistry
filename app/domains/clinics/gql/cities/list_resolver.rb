# frozen_string_literal: true

module Clinics
  module GQL
    module Cities
      # Cities where somebody practises: the app's city picker, which has one
      # entry until there are more.
      class ListResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          Clinic.approved.distinct.order(:city).pluck(:city_slug, :city).map { |slug, name| { slug:, name: } }
        end
      end
    end
  end
end
