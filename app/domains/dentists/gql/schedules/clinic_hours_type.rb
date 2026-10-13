# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # A dentist's hours at one clinic: the same person can keep different
      # hours in two places.
      class ClinicHoursType < ::Types::BaseObject
        graphql_name 'ClinicHours'

        field :clinic_id, ID, null: false
        field :clinic_name, String, null: false
        field :hours, [HoursType], null: false

        delegate :clinic_id, to: :object
        def clinic_name = object.clinic.name
        def hours = object.work_schedules.sort_by { |schedule| [(schedule.weekday + 6) % 7, schedule.starts_at] }
      end
    end
  end
end
