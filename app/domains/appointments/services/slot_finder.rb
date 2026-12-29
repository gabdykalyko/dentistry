# frozen_string_literal: true

module Appointments
  module Services
    # Turns a dentist's schedule at a clinic into the times a patient can
    # actually pick: inside working hours, not already taken, not in the past,
    # not on a day the dentist marked as off.
    #
    # A membership with no schedule returns no slots, and the booking form falls
    # back to asking for a free-form time. That keeps clinics we have not
    # onboarded properly from becoming unbookable.
    class SlotFinder
      SLOT_MINUTES = 30
      # How far ahead a patient may pick. Two months: a busy dentist's next
      # month can be full, and "after payday" or "after the holiday" is four to
      # eight weeks out. Further than that, a weekly schedule starts promising
      # days nobody has checked, and a visit booked that far ahead is the one
      # people forget (the reminder the day before is AppointmentReminderJob).
      HORIZON_DAYS = 60

      # The half hours of one date at which a visit of `minutes` still ends within
      # the schedule. Shared with SlotBoard, which needs the same arithmetic for
      # a whole page of dentists at once.
      def self.times_within(date, schedule, minutes = SLOT_MINUTES)
        current = Time.zone.local(date.year, date.month, date.day, schedule.starts_at.hour, schedule.starts_at.min)
        closing = closing_on(date, schedule.ends_at)
        times = []

        while current + minutes.minutes <= closing
          times << current
          current += SLOT_MINUTES.minutes
        end

        times
      end

      # 23:59 is how "until midnight" is written: the half hour before it counts.
      def self.closing_on(date, clock)
        closing = Time.zone.local(date.year, date.month, date.day, clock.hour, clock.min)
        clock.strftime('%H:%M') == '23:59' ? closing + 1.minute : closing
      end

      # Whether a visit of `minutes` at `time` would run into one of the `taken` stretches. A
      # dentist is one person, so these are all of theirs, at any clinic.
      def self.busy?(taken, time, minutes = SLOT_MINUTES)
        taken.any? { |from, to| from < time + minutes.minutes && to > time }
      end

      # What takes the dentists' time around these days, visits and «занято»
      # alike, but for the visit `except`: { dentist id => [[from, to], ...] }.
      def self.taken(dentist_profile_ids, from:, to:, except: nil)
        stretch = [from.beginning_of_day, to.end_of_day]
        visits = Appointment.taking_time.where.not(id: except&.id).overlapping(*stretch).where(dentist_profile_id: dentist_profile_ids)
                            .pluck(:dentist_profile_id, :requested_at, :duration_minutes)
                            .map { |id, at, minutes| [id, at, at + minutes.minutes] }
        busy = BusyTime.overlapping(*stretch).where(dentist_profile_id: dentist_profile_ids)
                       .pluck(:dentist_profile_id, :starts_at, :ends_at)

        (visits + busy).group_by(&:first).transform_values { |rows| rows.map { |row| row.drop(1) } }.tap { |all| all.default = [] }
      end

      # `minutes`: how long the visit is (ClinicMembership#visit_minutes).
      def initialize(membership, minutes: SLOT_MINUTES)
        @membership = membership
        @minutes = minutes
      end

      def schedule?
        schedules.any?
      end

      # Available times on one date, earliest first.
      def slots_on(date)
        return [] if date.blank? || out_of_horizon?(date) || day_off?(date)

        taken = self.class.taken(membership.dentist_profile_id, from: date, to: date)[membership.dentist_profile_id]

        schedules.select { |schedule| schedule.weekday == date.wday }
                 .flat_map { |schedule| self.class.times_within(date, schedule, minutes) }
                 .reject { |time| time <= Time.current || self.class.busy?(taken, time, minutes) }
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

      attr_reader :membership, :minutes

      def schedules
        @schedules ||= membership.bookable_hours
      end

      def day_off?(date)
        @days_off ||= DayOff.where(dentist_profile_id: membership.dentist_profile_id).at_clinic(membership.clinic_id).upcoming.to_a
        @days_off.any? { |day_off| day_off.dates.cover?(date) }
      end

      def out_of_horizon?(date)
        date < Date.current || date > Date.current + HORIZON_DAYS
      end
    end
  end
end
