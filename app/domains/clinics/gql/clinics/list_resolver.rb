# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class ListResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          Clinic.approved.includes(:clinic_branches).order(:city, :name)
        end
      end
    end
  end
end
