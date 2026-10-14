# frozen_string_literal: true

module Appointments
  module Services
    # Free times for a whole page of dentists at once.
    #
    # SlotFinder answers for one dentist and asks the database once per day it
    # looks at. That is fine on a profile page and ruinous on a listing: twenty
    # dentists across a week is a hundred and forty queries before anything is
    # rendered. This asks once for everything already booked and once for the
    # dentists' days off (the schedules come preloaded with the memberships),
    # then does the arithmetic in Ruby.
    #
    # Slots belong to a dentist *at a clinic*, not to a dentist — the same
    # person can hold different hours in two places — so the unit here is a
    # membership, and a card shows the hours of the clinic it names.
    class SlotBoard
      # A week is what fits a card without a horizontal scrollbar, and far
      # enough ahead that somebody looking for "as soon as possible" is served.
      DAYS = 7
      # A card shows four a day and keeps the rest behind "Показать ещё";
      # twelve covers a whole working day in half hours.
      PER_DAY = 12

      # `from`: the first day, for a list filtered to a date or a card paged
      # forward. Never before today.
      def initialize(memberships, dates: nil, days: DAYS, per_day: PER_DAY, from: nil)
        @memberships = Array(memberships)
        @dates = dates
        @days = days
        @per_day = per_day
        @from = [from || Date.current, Date.current].max
      end

      # The dates the board covers, whether or not anything is free on them:
      # a card's columns have to line up between one dentist and the next.
      def dates
        @dates ||= (0...@days).map { |offset| @from + offset }
      end

      # Ids of the dentists with at least one free time here, for the "coming in
      # on this day" filter. Exact rather than approximated from the weekday a
      # schedule covers, because a fully booked day must not be offered.
      def dentist_profile_ids_with_slots
        memberships.select { |membership| any_slots?(membership) }
                   .map(&:dentist_profile_id)
                   .uniq
      end

      # { Date => [Time, ...] }, only the dates that have something free.
      def slots_for(membership)
        board[membership.id] || {}
      end

      def any_slots?(membership)
        slots_for(membership).any?
      end

      private

      attr_reader :memberships, :per_day

      def board
        @board ||= memberships.to_h { |membership| [membership.id, free_times(membership)] }
      end

      def free_times(membership)
        schedules = membership.work_schedules.to_a
        return {} if schedules.empty?

        busy = taken[[membership.dentist_profile_id, membership.clinic_id]] || Set.new

        off = days_off[membership.dentist_profile_id] || []

        dates.each_with_object({}) do |date, acc|
          next if off.any? { |day_off| day_off.dates.cover?(date) }

          times = free_times_on(date, schedules, busy)
          acc[date] = times if times.any?
        end
      end

      def free_times_on(date, schedules, busy)
        now = Time.current

        schedules.select { |schedule| schedule.weekday == date.wday }
                 .flat_map { |schedule| SlotFinder.times_within(date, schedule) }
                 .reject { |time| time <= now || busy.include?(time) }
                 .sort
                 .first(per_day)
      end

      # One query for the whole page, grouped by dentist.
      def days_off
        @days_off ||= if memberships.empty?
                        {}
                      else
                        DayOff.where(dentist_profile_id: memberships.map(&:dentist_profile_id).uniq)
                              .covering(dates).group_by(&:dentist_profile_id)
                      end
      end

      # One query for the whole page. The dentist and clinic lists are matched
      # separately, so this can pull a few rows for pairs nobody asked about;
      # they are keyed by the exact pair afterwards and simply never looked up.
      def taken
        return @taken if defined?(@taken)

        @taken = memberships.empty? ? {} : taken_rows
      end

      def taken_rows
        rows = Appointment
               .where(status: SlotFinder::TAKEN_STATUSES)
               .where(requested_at: dates.first.beginning_of_day..dates.last.end_of_day)
               .where(dentist_profile_id: memberships.map(&:dentist_profile_id).uniq)
               .where(clinic_id: memberships.map(&:clinic_id).uniq)
               .pluck(:dentist_profile_id, :clinic_id, :requested_at)

        rows.group_by { |dentist_id, clinic_id, _| [dentist_id, clinic_id] }
            .transform_values { |group| group.to_set { |_, _, time| time.change(sec: 0, usec: 0) } }
      end
    end
  end
end
