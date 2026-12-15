# frozen_string_literal: true

module Clinics
  module GQL
    module Details
      # A clinic's page in the app. Public, like the site's /clinic/:id; only
      # an approved clinic is shown.
      class ShowResolver < ::BaseResolver
        type Type, null: true

        argument :id, ID, required: true

        def resolve(id:)
          Clinic.approved
                .includes(:clinic_branches, :opening_hours, { clinic_services: %i[service service_variant] },
                          { logo_attachment: :blob }, { photos_attachments: :blob })
                .find_by(id:)
        end
      end
    end
  end
end
