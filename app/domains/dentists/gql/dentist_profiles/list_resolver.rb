# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ListResolver < ::BaseResolver
        type [Type], null: false

        argument :city, String, required: false
        argument :city_slug, String, required: false,
                                     description: 'City as it appears in landing page URLs, e.g. "almaty".'
        argument :clinic_id, ID, required: false
        argument :query, String, required: false
        argument :service_slug, String, required: false,
                                        description: 'Procedure offered by a clinic the dentist works at.'
        argument :specialization_id, ID, required: false
        argument :specialization_slug, String, required: false

        def resolve(city: nil, city_slug: nil, clinic_id: nil, query: nil, service_slug: nil,
          specialization_id: nil, specialization_slug: nil)
          profiles = DentistProfile.approved.includes(:user, :specializations, clinic_memberships: :clinic)
          profiles = profiles.joins(:clinics).merge(Clinic.in_city(city)).distinct if city.present?
          profiles = profiles.in_city_slug(city_slug) if city_slug.present?
          if clinic_id.present?
            profiles = profiles.joins(:clinic_memberships)
                               .where(clinic_memberships: { clinic_id: clinic_id })
                               .distinct
          end
          profiles = profiles.with_specialization(specialization_id) if specialization_id.present?
          profiles = profiles.with_specialization_slug(specialization_slug) if specialization_slug.present?
          profiles = profiles.offering_service_slug(service_slug) if service_slug.present?
          profiles = profiles.search(query) if query.present?
          profiles.order(updated_at: :desc)
        end
      end
    end
  end
end
