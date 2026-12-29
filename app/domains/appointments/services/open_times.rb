# frozen_string_literal: true

module Appointments
  module Services
    # The starts the clinic can put a visit at on one day, for the form that
    # moves or makes one: the doctor's free half hours, and apart from them the
    # free ones outside their hours, which only the clinic may use. Lengths are
    # checked on saving: a long visit may not fit into every start.
    class OpenTimes
      # What «outside the hours» reaches to.
      DAY = (7 * 60)...(22 * 60)

      # `except`: the visit being moved, whose own time is free for it.
      def initialize(membership, date, except: nil)
        @membership = membership
        @date = date
        @except = except
      end

      def day_off?
        DayOff.where(dentist_profile_id: @membership.dentist_profile_id).at_clinic(@membership.clinic_id).covering([@date]).exists?
      end

      def within = @within ||= free(working)

      def outside = free(DAY.step(SlotFinder::SLOT_MINUTES).map { |minutes| time(minutes) } - working)

      private

      def working
        @working ||= begin
          rows = @membership.bookable_hours
          if rows.empty?
            BookingTime::FREE_FORM_MINUTES.step(SlotFinder::SLOT_MINUTES).map { |minutes| time(minutes) }
          else
            rows.select { |row| row.weekday == @date.wday }.flat_map { |row| SlotFinder.times_within(@date, row) }.sort
          end
        end
      end

      # The half hour under way is still offered: somebody may be at the desk.
      def free(times)
        times.reject { |at| at <= SlotFinder::SLOT_MINUTES.minutes.ago || SlotFinder.busy?(taken, at) }
      end

      def taken
        @taken ||= SlotFinder.taken(@membership.dentist_profile_id, from: @date, to: @date, except: @except)[@membership.dentist_profile_id]
      end

      def time(minutes) = @date.in_time_zone.change(hour: minutes / 60, min: minutes % 60)
    end
  end
end
