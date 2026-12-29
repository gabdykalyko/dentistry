# frozen_string_literal: true

module Appointments
  module Services
    # What the cabinet's calendar shows: a column per doctor for one day of a
    # clinic, or a column per day for one doctor. Hours, days off, visits and
    # the free time between them, in minutes since midnight, Almaty time.
    #
    # A clinic sees its own visits. A visit of the same doctor at another clinic
    # is only a stretch «занят в другом месте»: its row is never loaded, so
    # neither a name nor the other clinic can reach the page.
    class Calendar
      # What takes up a doctor's day. Declined and called off requests stay in
      # «Заявки».
      SHOWN = %w[pending confirmed completed].freeze
      # Without published hours a request takes a wished-for time (BookingTime).
      FREE_FORM = [[BookingTime::FREE_FORM_MINUTES.first, BookingTime::FREE_FORM_MINUTES.last]].freeze

      # kind: :visit (with its `record`) or :elsewhere (nothing but the time).
      Event = Data.define(:kind, :from, :to, :record) do
        def visit? = kind == :visit
        def elsewhere? = kind == :elsewhere
        def minutes = to - from
      end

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

      attr_reader :clinic

      def column(dentist, date)
        CalendarColumn.new(dentist:, date:, hours: hours_on(dentist, date), day_off: day_off?(dentist, date),
                           events: events.fetch([dentist.id, date], []))
      end

      def hours_on(dentist, date)
        places = @memberships.select { |membership| membership.dentist_profile_id == dentist.id }
        rows = places.flat_map(&:bookable_hours)
        return places.any? ? FREE_FORM : [] if rows.empty?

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

      def day_off?(dentist, date)
        days_off.fetch(dentist.id, []).any? { |day_off| day_off.dates.cover?(date) }
      end

      def days_off
        @days_off ||= DayOff.where(dentist_profile_id: everyone.map(&:id)).covering(@dates).group_by(&:dentist_profile_id)
      end

      # { [dentist id, date] => [Event, ...] }
      def events
        @events ||= (named_visits + visits_elsewhere).group_by(&:first).transform_values { |rows| rows.map(&:last).sort_by(&:from) }
      end

      def named_visits
        records.map { |visit| [key(visit.dentist_profile_id, visit.requested_at), event(:visit, visit.requested_at, visit.ends_at, visit)] }
      end

      def records
        @records ||= begin
          scope = clinic ? shown.where(clinic_id: clinic.id) : shown.where(dentist_profile_id: @own.id)
          scope.includes(:patient, :clinic, dentist_profile: :user).to_a
        end
      end

      # Only the times: nothing else about them is this clinic's business.
      def visits_elsewhere
        return [] if clinic.nil?

        shown.where.not(clinic_id: clinic.id).where(dentist_profile_id: @memberships.map(&:dentist_profile_id))
             .pluck(:dentist_profile_id, :requested_at)
             .map { |dentist_id, at| [key(dentist_id, at), event(:elsewhere, at, at + SlotFinder::SLOT_MINUTES.minutes)] }
      end

      def shown
        Appointment.where(status: SHOWN, requested_at: @dates.min.beginning_of_day..@dates.max.end_of_day)
      end

      # Doctors who have left the team but saw somebody here on these days.
      def gone
        clinic ? records.map(&:dentist_profile) : []
      end

      def key(dentist_id, time) = [dentist_id, time.in_time_zone.to_date]

      def event(kind, starts_at, ends_at, record = nil)
        from = minutes(starts_at.in_time_zone)
        Event.new(kind:, from:, to: [from + ((ends_at - starts_at) / 60).to_i, 24 * 60].min, record:)
      end

      def minutes(time) = (time.hour * 60) + time.min

      # 23:59 is how "until midnight" is stored.
      def closing(clock)
        total = minutes(clock)
        total == (24 * 60) - 1 ? 24 * 60 : total
      end
    end
  end
end
