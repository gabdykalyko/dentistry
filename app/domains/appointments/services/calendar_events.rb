# frozen_string_literal: true

module Appointments
  module Services
    # What fills the calendar on some days. For a clinic, its own visits come
    # with their patients; of what its doctors have at another clinic only the
    # time is read, never the row, so neither a name nor the other clinic can
    # reach the page. Without a clinic it is a doctor's own calendar.
    class CalendarEvents
      # Declined and called off requests stay in «Заявки».
      SHOWN = %w[pending confirmed completed no_show].freeze

      # kind: :visit or :busy (with its `record`), or :elsewhere (nothing but the
      # time).
      Event = Data.define(:kind, :from, :to, :record) do
        def visit? = kind == :visit
        def busy? = kind == :busy
        def elsewhere? = kind == :elsewhere
        def minutes = to - from
      end

      def initialize(clinic:, own:, dentist_ids:, dates:)
        @clinic = clinic
        @dentist_ids = own ? [own.id] : dentist_ids
        @dates = dates
      end

      # { [dentist id, date] => [Event, ...] }
      def by_day
        (named_visits + visits_elsewhere + busy_times).group_by(&:first)
                                                      .transform_values { |rows| rows.map(&:last).sort_by(&:from) }
      end

      def visits
        @visits ||= begin
          scope = clinic ? shown.where(clinic_id: clinic.id) : shown.where(dentist_profile_id: dentist_ids)
          scope.includes(:patient, :clinic, :service, dentist_profile: :user).to_a
        end
      end

      private

      attr_reader :clinic, :dentist_ids

      def named_visits
        visits.map { |visit| [key(visit.dentist_profile_id, visit.requested_at), event(:visit, visit.requested_at, visit.ends_at, visit)] }
      end

      # «Занято» put by another clinic is that clinic's: only the time of it.
      def busy_times
        BusyTime.where(dentist_profile_id: dentist_ids).overlapping(*stretch).map do |busy|
          kind = clinic && busy.clinic_id && busy.clinic_id != clinic.id ? :elsewhere : :busy
          [key(busy.dentist_profile_id, busy.starts_at), event(kind, busy.starts_at, busy.ends_at, (busy if kind == :busy))]
        end
      end

      # Only the times: nothing else about them is this clinic's business.
      def visits_elsewhere
        return [] if clinic.nil?

        shown.where.not(clinic_id: clinic.id).where(dentist_profile_id: dentist_ids)
             .pluck(:dentist_profile_id, :requested_at, :duration_minutes)
             .map { |dentist_id, at, length| [key(dentist_id, at), event(:elsewhere, at, at + length.minutes)] }
      end

      def shown
        Appointment.where(status: SHOWN).overlapping(*stretch)
      end

      def key(dentist_id, time) = [dentist_id, time.in_time_zone.to_date]

      def event(kind, starts_at, ends_at, record = nil)
        from = minutes(starts_at.in_time_zone)
        Event.new(kind:, from:, to: [from + ((ends_at - starts_at) / 60).to_i, 24 * 60].min, record:)
      end

      def stretch = [@dates.min.beginning_of_day, @dates.max.end_of_day]

      def minutes(time) = (time.hour * 60) + time.min
    end
  end
end
