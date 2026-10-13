# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      # What a dentist needs to see about their own time: the hours they keep at
      # each clinic and the days they have marked off.
      class Type < ::Types::BaseObject
        graphql_name 'MySchedule'

        field :clinics, [ClinicHoursType], null: false
        field :days_off, [DayOffType], null: false

        def clinics = object.clinic_memberships.active.includes(:clinic, :work_schedules).order('clinics.name')
        def days_off = object.days_off.upcoming
      end
    end
  end
end
