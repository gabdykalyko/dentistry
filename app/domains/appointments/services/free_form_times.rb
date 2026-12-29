# frozen_string_literal: true

module Appointments
  module Services
    # Where neither the doctor nor the clinic published hours, a patient asks for
    # a wished-for time (BookingTime). Offered are only the ones that would be
    # accepted: not past, not a day off, not beside another visit.
    class FreeFormTimes
      DAYS = 14

      def initialize(membership, minutes: SlotFinder::SLOT_MINUTES)
        @membership = membership
        @minutes = minutes
      end

      # [{ date: '2027-01-12', times: ['2027-01-12T09:00:00+05:00', ...] }],
      # only the days with something free.
      def days
        dates = (0...DAYS).map { |offset| Date.current + offset }
        off = DayOff.where(dentist_profile_id:).at_clinic(membership.clinic_id).covering(dates).to_a
        taken = SlotFinder.taken(dentist_profile_id, from: dates.first, to: dates.last)[dentist_profile_id]

        dates.filter_map do |date|
          next if off.any? { |day_off| day_off.dates.cover?(date) }

          times = free_on(date, taken)
          { date: date.iso8601, times: times.map(&:iso8601) } if times.any?
        end
      end

      private

      attr_reader :membership

      delegate :dentist_profile_id, to: :membership

      def free_on(date, taken)
        start = date.in_time_zone
        BookingTime::FREE_FORM_MINUTES.step(SlotFinder::SLOT_MINUTES)
                                      .map { |minutes| start.change(hour: minutes / 60, min: minutes % 60) }
                                      .reject { |time| time <= Time.current || SlotFinder.busy?(taken, time, @minutes) }
      end
    end
  end
end
