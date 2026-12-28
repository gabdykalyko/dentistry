# frozen_string_literal: true

module Clinics
  module Services
    # A week of hours as the cabinet's form sends it: up to a few stretches a
    # day, as "HH:MM". For a clinic's opening hours and for a doctor's schedule.
    class WeekHours
      CLOCK = /\A([01]\d|2[0-3]):[0-5]\d\z/
      VISIT_MINUTES = Appointments::Services::SlotFinder::SLOT_MINUTES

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

      # The visits these hours no longer cover. A week left empty means "no
      # hours published", which takes a wished-for time: nothing is outside it.
      def outside(appointments)
        return [] if days.values.all?(&:empty?)

        appointments.reject { |appointment| covers?(appointment.scheduled_at || appointment.requested_at) }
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

      private

      def stretches(rows)
        return [] unless rows.respond_to?(:values)

        rows.values.map { |row| [row['from'].to_s.first(5), row['to'].to_s.first(5)] }
            .reject { |pair| pair.all?(&:blank?) }
            .sort
      end

      def sound?(list)
        list.all? { |from, to| clock?(from) && clock?(to) && from < to } &&
          list.each_cons(2).all? { |(_, ends), (starts, _)| starts >= ends }
      end

      def clock?(value)
        value.match?(CLOCK) && (!@half_hours || (minutes(value) % VISIT_MINUTES).zero?)
      end

      def covers?(time)
        at = time.in_time_zone
        start = (at.hour * 60) + at.min
        days.fetch(at.wday).any? { |from, to| minutes(from) <= start && start + VISIT_MINUTES <= closing(to) }
      end

      def minutes(value)
        hours, rest = value.split(':').map(&:to_i)
        (hours * 60) + rest
      end

      # 23:59 is how "until midnight" is written.
      def closing(value) = value == '23:59' ? 24 * 60 : minutes(value)
    end
  end
end
