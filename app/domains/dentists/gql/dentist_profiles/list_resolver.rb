# frozen_string_literal: true

module Dentists
  module GQL
    module DentistProfiles
      class ListResolver < ::BaseResolver
        type [Type], null: false

        argument :city, String, required: false
        argument :clinic_id, ID, required: false
        argument :query, String, required: false
        argument :specialization_id, ID, required: false

        def resolve(city: nil, clinic_id: nil, query: nil, specialization_id: nil)
          profiles = DentistProfile.approved.includes(:user, :specializations, clinic_memberships: :clinic)
          profiles = profiles.joins(:clinics).merge(Clinic.in_city(city)).distinct if city.present?
          if clinic_id.present?
            profiles = profiles.joins(:clinic_memberships)
                               .where(clinic_memberships: { clinic_id: clinic_id })
                               .distinct
          end
          profiles = profiles.with_specialization(specialization_id) if specialization_id.present?
          profiles = profiles.search(query) if query.present?
          profiles.order(updated_at: :desc)
        end
      end
    end
  end
end
