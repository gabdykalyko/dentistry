# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class ListResolver < ::BaseResolver
        type [Type], null: false

        argument :city_slug, String, required: false,
                                     description: 'City as it appears in landing page URLs, e.g. "almaty".'

        def resolve(city_slug: nil)
          clinics = Clinic.approved.includes(:clinic_branches).order(:city, :name)
          clinics = clinics.in_city_slug(city_slug) if city_slug.present?
          clinics
        end
      end
    end
  end
end
