# frozen_string_literal: true

module Appointments
  module Services
    # Turns a dentist's schedule at a clinic into the times a patient can
    # actually pick: inside working hours, not already taken, not in the past.
    #
    # A membership with no schedule returns no slots, and the booking form falls
    # back to asking for a free-form time. That keeps clinics we have not
    # onboarded properly from becoming unbookable.
    class SlotFinder
      SLOT_MINUTES = 30
      # How far ahead a patient may pick.
      HORIZON_DAYS = 30
      TAKEN_STATUSES = %w[pending confirmed].freeze

      # The half hours a schedule covers on one date. Shared with SlotBoard,
      # which needs the same arithmetic for a whole page of dentists at once.
      def self.times_within(date, schedule)
        current = Time.zone.local(date.year, date.month, date.day, schedule.starts_at.hour, schedule.starts_at.min)
        closing = Time.zone.local(date.year, date.month, date.day, schedule.ends_at.hour, schedule.ends_at.min)
        times = []

        while current + SLOT_MINUTES.minutes <= closing
          times << current
          current += SLOT_MINUTES.minutes
        end

        times
      end

      def initialize(membership)
        @membership = membership
      end

      def schedule?
        schedules.any?
      end

      # Available times on one date, earliest first.
      def slots_on(date)
        return [] if date.blank? || out_of_horizon?(date)

        taken = taken_at_times(date)

        schedules.select { |schedule| schedule.weekday == date.wday }
                 .flat_map { |schedule| self.class.times_within(date, schedule) }
                 .reject { |time| time <= Time.current || taken.include?(time) }
                 .sort
      end

      # The next dates that have at least one free slot, so the form can offer
      # something rather than an empty calendar.
      def dates_with_slots(limit: 14)
        dates = []

        (0...HORIZON_DAYS).each do |offset|
          break if dates.size >= limit

          date = Date.current + offset
          dates << date if slots_on(date).any?
        end

        dates
      end

      def available?(time)
        return false if time.blank?

        slots_on(time.to_date).include?(time.change(sec: 0, usec: 0))
      end

      private

      attr_reader :membership

      def schedules
        @schedules ||= membership.work_schedules.in_order.to_a
      end

      def out_of_horizon?(date)
        date < Date.current || date > Date.current + HORIZON_DAYS
      end

      def taken_at_times(date)
        Appointment.where(
          dentist_profile_id: membership.dentist_profile_id,
          clinic_id: membership.clinic_id,
          status: TAKEN_STATUSES,
          requested_at: date.all_day
        ).pluck(:requested_at).to_set { |time| time.change(sec: 0, usec: 0) }
      end
    end
  end
end
