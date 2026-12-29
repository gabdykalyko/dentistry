# frozen_string_literal: true

module Appointments
  module Services
    # One doctor's day in the calendar: the hours they work, what is in them and
    # what is left. Times are minutes since midnight.
    class CalendarColumn
      # An event and where it stands when two overlap: its lane of so many.
      Placed = Data.define(:event, :lane, :lanes)
      # A line of the phone's list: an event, or a :free or :break stretch.
      Line = Data.define(:kind, :from, :to, :event)

      attr_reader :dentist, :date, :hours, :events

      def initialize(dentist:, date:, hours:, day_off:, events:)
        @dentist = dentist
        @date = date
        @hours = hours
        @day_off = day_off
        @events = events
      end

      def day_off? = @day_off

      # Working hours, none of them on a day off.
      def open_hours = day_off? ? [] : hours

      def idle? = open_hours.empty? && events.empty?

      # Everything that takes room in the grid.
      def stretches = open_hours + events.map { |event| [event.from, event.to] }

      # The parts of [first, last] when the doctor does not work: before and
      # after the hours and the break between two stretches.
      def closed(first, last) = subtract([[first, last]], open_hours)

      # What is left of the hours.
      def free = subtract(open_hours, events.map { |event| [event.from, event.to] })

      # Where a click takes time: the free half hours, today's earlier ones too.
      def cells
        return [] if date.past?

        free.flat_map { |from, to| from.step(to - 1, SlotFinder::SLOT_MINUTES).map { |start| [start, [start + SlotFinder::SLOT_MINUTES, to].min] } }
      end

      def placed
        clusters.flat_map do |cluster|
          lanes = []
          spots = cluster.map do |event|
            lane = lanes.index { |ends| ends <= event.from } || lanes.size
            lanes[lane] = event.to
            [event, lane]
          end
          spots.map { |event, lane| Placed.new(event:, lane:, lanes: lanes.size) }
        end
      end

      # The day from top to bottom, for a phone.
      def lines
        lines = events.map { |event| Line.new(kind: event.kind, from: event.from, to: event.to, event:) }
        lines += free.map { |from, to| Line.new(kind: :free, from:, to:, event: nil) }
        lines += breaks.map { |from, to| Line.new(kind: :break, from:, to:, event: nil) }
        lines.sort_by { |line| [line.from, line.to] }
      end

      private

      # The usual break: between two stretches of the same day, unless somebody
      # is seen in it.
      def breaks
        gaps = open_hours.each_cons(2).filter_map { |(_, ends), (starts, _)| [ends, starts] if starts > ends }
        subtract(gaps, events.map { |event| [event.from, event.to] })
      end

      def clusters
        events.sort_by(&:from).each_with_object([]) do |event, clusters|
          if clusters.any? && event.from < clusters.last.map(&:to).max
            clusters.last << event
          else
            clusters << [event]
          end
        end
      end

      def subtract(stretches, taken)
        taken.reduce(stretches) do |left, (from, to)|
          left.flat_map do |start, finish|
            next [[start, finish]] if to <= start || from >= finish

            [[start, from], [to, finish]].select { |a, b| a < b }
          end
        end
      end
    end
  end
end
