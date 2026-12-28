# frozen_string_literal: true

module Clinics
  module GQL
    module Services
      class ListResolver < ::BaseResolver
        type [Type], null: false

        argument :city_slug, String, required: false,
                                     description: 'Only procedures somebody in this city does.'

        def resolve(city_slug: nil)
          services = Service.includes(:service_variants).order(:category, :position, :name)
          return services if city_slug.blank?

          doctors = DentistProfile.approved.in_city_slug(city_slug)
          offered = DentistProfile.offers(Service.all).where(dentist_profile_id: doctors.select(:id))
          services.where(id: offered.select('clinic_services.service_id'))
        end
      end
    end
  end
end
