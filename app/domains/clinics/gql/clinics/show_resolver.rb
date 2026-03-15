# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class ShowResolver < ::BaseResolver
        type Type, null: true

        argument :id, ID, required: true

        def resolve(id:)
          Clinic.approved.includes(
            :clinic_branches,
            { clinic_services: %i[service service_variant] },
            { dentist_profiles: :user }
          ).find_by(id: id)
        end
      end
    end
  end
end
