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
                                 description: 'How many days with free time to return, soonest first. Default 14, ' \
                                              'at most the booking horizon.'

        # Every free half hour of the day, not a card's handful.
        ALL_DAY = 48

        argument :from, GraphQL::Types::ISO8601Date, required: false,
                                                     description: 'First day to look at; today when omitted or past.'

        argument :service_id, ID, required: false,
                                  description: 'Only times into which this procedure fits, at the length the clinic set.'

        def resolve(dentist_profile_id:, clinic_id:, days: 14, from: nil, service_id: nil)
          membership = ClinicMembership.listed.includes(:work_schedules, clinic: :opening_hours).find_by(dentist_profile_id:, clinic_id:)
          return [] if membership.nil?

          # A board rather than SlotFinder: two queries for the whole horizon
          # instead of one per day, which at two months is a hundred and twenty.
          horizon = ::Appointments::Services::SlotFinder::HORIZON_DAYS
          start = [from || Date.current, Date.current].max
          remaining = (Date.current + horizon - start).to_i + 1
          return [] unless remaining.positive?

          service = Service.find_by(id: service_id) if service_id
          board = ::Appointments::Services::SlotBoard.new(membership, days: remaining, per_day: ALL_DAY, from: start, service:)
          board.slots_for(membership).first(days.clamp(1, horizon)).map { |date, times| { date:, times: } }
        end
      end
    end
  end
end
