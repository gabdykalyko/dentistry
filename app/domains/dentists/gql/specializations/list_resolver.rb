# frozen_string_literal: true

module Dentists
  module GQL
    module Specializations
      class ListResolver < ::BaseResolver
        type [GQL::Specializations::Type], null: false

        argument :city_slug, String, required: false,
                                     description: 'Only specialities with a dentist in this city.'

        def resolve(city_slug: nil)
          return Specialization.all if city_slug.blank?

          doctors = DentistProfile.approved.in_city_slug(city_slug)
          Specialization.where(id: DentistSpecialization.where(dentist_profile_id: doctors.select(:id))
                                                        .select(:specialization_id))
        end
      end
    end
  end
end
