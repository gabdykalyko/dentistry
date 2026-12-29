# frozen_string_literal: true

module Clinics
  module Services
    # A week of hours as the cabinet's form sends it: up to a few stretches a
    # day, as "HH:MM". For a clinic's opening hours and for a doctor's schedule.
    class WeekHours
      CLOCK = /\A([01]\d|2[0-3]):[0-5]\d\z/
      VISIT_MINUTES = Appointments::Services::SlotFinder::SLOT_MINUTES
      DAY = 24 * 60

      # { weekday => [[from, to], ...] } and the weekdays filled in wrong.
      attr_reader :days, :invalid_days

      # input: { "1" => { "0" => { "from" => "09:00", "to" => "13:00" } } }
      # half_hours: a schedule is cut into visits, so it starts and ends on one.
      def initialize(input, half_hours:)
        @half_hours = half_hours
        @days = (0..6).index_with { |weekday| stretches(input&.[](weekday.to_s)) }
        @invalid_days = @days.reject { |_, list| sound?(list) }.keys
      end

      def valid? = invalid_days.empty?

      # What a form was filled from: compared on save, so an older open form
      # does not wipe what somebody else saved meanwhile.
      def self.version(records, from:, to:)
        rows = records.map { |row| [row.weekday, row[from].strftime('%H:%M'), row[to].strftime('%H:%M')] }
        Digest::SHA256.hexdigest(rows.sort.to_json).first(16)
      end

      # The visits these hours no longer cover. A week left empty means "no
      # hours published", which takes a wished-for time: nothing is outside it.
      def outside(appointments)
        return [] if days.values.all?(&:empty?)

        appointments.reject { |appointment| covers?(appointment.scheduled_at || appointment.requested_at, appointment.duration_minutes) }
      end

      # Two admins can press «Сохранить» at once: the second waits for the first
      # on the owner's row, then finds the hours changed and saves nothing.
      def save_unless_changed!(owner, records, seen:, **columns)
        owner.with_lock do
          records.reload
          next false if self.class.version(records.to_a, **columns) != seen

          save!(records, **columns)
          true
        end
      end

      # Replaces the rows of `records` (opening_hours or work_schedules).
      def save!(records, from:, to:)
        records.transaction do
          records.destroy_all
          days.each do |weekday, list|
            list.each { |start, finish| records.create!(weekday:, from => start, to => finish) }
          end
        end
      end

      # Opening hours as a doctor's form takes them: [{ weekday => [[from, to]] },
      # weekdays changed]. Visits are on the half hour, so other times are
      # rounded inward and said so: no day is dropped without a word.
      def self.on_the_half_hour(opening_hours)
        rounded = []
        days = opening_hours.group_by(&:weekday).to_h do |weekday, rows|
          [weekday, rows.filter_map { |row| inward(row) { rounded << weekday } }]
        end
        [days, rounded.uniq]
      end

      # One stretch as ["HH:MM", "HH:MM"], yielding when its times had to move.
      def self.inward(row)
        from, to = [row.opens_at, row.closes_at].map { |time| minutes_of(time) }
        to = DAY if to == DAY - 1
        first = (from + VISIT_MINUTES - 1) / VISIT_MINUTES * VISIT_MINUTES
        last = to / VISIT_MINUTES * VISIT_MINUTES
        yield if [first, last] != [from, to]
        [first, last].map { |total| clock_text(total % DAY) } if first < last
      end

      def self.minutes_of(time) = (time.hour * 60) + time.min

      def self.clock_text(minutes) = minutes.divmod(60).map { |part| part.to_s.rjust(2, '0') }.join(':')

      private

      def stretches(rows)
        return [] unless rows.respond_to?(:values)

        rows.values.map { |row| [row['from'].to_s.first(5), midnight(row['to'].to_s.first(5))] }
            .reject { |pair| pair.all?(&:blank?) }
            .sort
      end

      # "Until 00:00" is the end of the day, stored as 23:59 (a time column has
      # no 24:00). A browser's half-hour field offers 00:00 and refuses 23:59.
      def midnight(value) = value == '00:00' ? '23:59' : value

      def sound?(list)
        list.all? { |from, to| clock?(from) && clock?(to) && from < to } &&
          list.each_cons(2).all? { |(_, ends), (starts, _)| starts >= ends }
      end

      def clock?(value)
        value.match?(CLOCK) && (!@half_hours || (closing(value) % VISIT_MINUTES).zero?)
      end

      def covers?(time, length)
        at = time.in_time_zone
        start = (at.hour * 60) + at.min
        days.fetch(at.wday).any? { |from, to| minutes(from) <= start && start + length <= closing(to) }
      end

      def minutes(value)
        hours, rest = value.split(':').map(&:to_i)
        (hours * 60) + rest
      end

      def closing(value) = value == '23:59' ? DAY : minutes(value)
    end
  end
end
