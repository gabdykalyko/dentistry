# frozen_string_literal: true

module Appointments
  module Services
    # What the cabinet's calendar shows: a column per doctor for one day of a
    # clinic, or a column per day for one doctor. Hours, days off, visits and
    # the free time between them, in minutes since midnight, Almaty time.
    #
    # A clinic sees its own visits. What the same doctor has at another
    # clinic is only a stretch «занят в другом месте» (CalendarEvents).
    class Calendar
      # Without published hours a request takes a wished-for time (BookingTime).
      FREE_FORM = [[BookingTime::FREE_FORM_MINUTES.first, BookingTime::FREE_FORM_MINUTES.last]].freeze

      # `dentists`: whose columns; `clinic`: whose visits may be shown by name,
      # nil for the doctor's own calendar, which has all of theirs.
      def self.for_clinic(clinic, dates:, dentist_id: nil)
        new(clinic:, memberships: clinic.clinic_memberships.active, dates:, dentist_id:)
      end

      def self.for_dentist(dentist, dates:)
        new(clinic: nil, memberships: dentist.clinic_memberships.active, dates:, dentist_id: dentist.id, own: dentist)
      end

      def initialize(clinic:, memberships:, dates:, dentist_id: nil, own: nil)
        @clinic = clinic
        @memberships = memberships.includes(:work_schedules, clinic: :opening_hours, dentist_profile: :user).to_a
        @dates = dates
        @dentist_id = dentist_id
        @own = own
      end

      # One day: a column per doctor, those who work that day first. Several
      # days: a column per day.
      def columns
        @columns ||= dentists.product(@dates).map { |dentist, date| column(dentist, date) }
                             .sort_by.with_index { |column, index| [@dates.one? && column.idle? ? 1 : 0, index] }
      end

      # The doctors there are to choose from, by name.
      def dentists
        chosen = everyone.select { |dentist| dentist.id == @dentist_id }
        chosen.presence || everyone
      end

      def everyone
        @everyone ||= (@memberships.map(&:dentist_profile) + [@own].compact + gone).uniq.sort_by { |dentist| dentist.user.full_name }
      end

      # The hours of the grid: from the earliest to the latest thing in it,
      # whole hours.
      def range
        @range ||= begin
          stretches = columns.flat_map(&:stretches)
          first, last = stretches.empty? ? FREE_FORM.first : [stretches.map(&:first).min, stretches.map(&:last).max]
          [first / 60 * 60, (last / 60.0).ceil * 60]
        end
      end

      private

      def column(dentist, date)
        CalendarColumn.new(dentist:, date:, hours: hours_on(dentist, date), day_off: day_off?(dentist, date),
                           events: events.fetch([dentist.id, date], []))
      end

      def hours_on(dentist, date)
        places = @memberships.select { |membership| membership.dentist_profile_id == dentist.id }
        open = places.reject { |membership| closed?(membership, date) }
        rows = open.flat_map(&:bookable_hours)
        return open.any? ? FREE_FORM : [] if rows.empty?

        merge(rows.select { |row| row.weekday == date.wday }.map { |row| [minutes(row.starts_at), closing(row.ends_at)] })
      end

      # A doctor's own day has the hours of several clinics: overlapping ones
      # are one stretch.
      def merge(stretches)
        stretches.sort.each_with_object([]) do |(from, to), merged|
          if merged.any? && from < merged.last.last
            merged.last[1] = [merged.last.last, to].max
          else
            merged << [from, to]
          end
        end
      end

      # Closed everywhere they could be seen on this calendar.
      def day_off?(dentist, date)
        places = @memberships.select { |membership| membership.dentist_profile_id == dentist.id }
        places.any? && places.all? { |membership| closed?(membership, date) }
      end

      def closed?(membership, date)
        days_off.fetch(membership.dentist_profile_id, []).any? { |day_off| day_off.closes?(membership.clinic_id, date) }
      end

      def days_off
        @days_off ||= DayOff.where(dentist_profile_id: everyone.map(&:id)).covering(@dates).group_by(&:dentist_profile_id)
      end

      def events
        @events ||= loaded.by_day
      end

      def loaded
        @loaded ||= CalendarEvents.new(clinic: @clinic, own: @own, dentist_ids: @memberships.map(&:dentist_profile_id).uniq, dates: @dates)
      end

      # Doctors who have left the team but saw somebody here on these days.
      def gone = @clinic ? loaded.visits.map(&:dentist_profile) : []

      def minutes(time) = (time.hour * 60) + time.min

      # 23:59 is how "until midnight" is stored.
      def closing(clock)
        total = minutes(clock)
        total == (24 * 60) - 1 ? 24 * 60 : total
      end
    end
  end
end
