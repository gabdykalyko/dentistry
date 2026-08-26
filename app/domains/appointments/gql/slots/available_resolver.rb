# frozen_string_literal: true

module Appointments
  module GQL
    module Slots
      # The times a patient can actually pick for a dentist at a clinic. Public:
      # a guest has to see them before deciding to book.
      class AvailableResolver < ::BaseResolver
        type [Type], null: false

        argument :dentist_profile_id, ID, required: true
        argument :clinic_id, ID, required: true
        argument :days, Integer, required: false,
                                 description: 'How many days with free time to return, newest first. Default 14.'

        def resolve(dentist_profile_id:, clinic_id:, days: 14)
          membership = ClinicMembership.active.find_by(
            dentist_profile_id:,
            clinic_id:
          )
          return [] if membership.nil?

          finder = ::Appointments::Services::SlotFinder.new(membership)

          finder.dates_with_slots(limit: days.clamp(1, 30)).map do |date|
            { date:, times: finder.slots_on(date) }
          end
        end
      end
    end
  end
end
