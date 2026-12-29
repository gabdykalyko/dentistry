# frozen_string_literal: true

module Dentists
  module Services
    # "Не принимаю с … по …": the dates stop offering free times at once, on
    # the site and in the app. Requests already made for those dates are not
    # touched: the clinic answers them like any other. AddDayOff,
    # RemoveDayOff and Account::DaysOffController call it.
    class DaysOff
      Result = Data.define(:day_off, :error_code, :field, :affected) do
        def success? = error_code.nil?
      end

      HAS_APPOINTMENTS = 'DAY_OFF_HAS_APPOINTMENTS'

      # `clinic`: the clinic closing a day for its doctor; other clinics are not
      # touched. Without it, the doctor's own day off, everywhere.
      def initialize(dentist_profile, clinic: nil)
        @dentist = dentist_profile
        @clinic = clinic
      end

      # `keep`: the visits on those dates the dentist has seen and leaves as
      # they are (true: whatever there is). While there are others, nothing is
      # saved and they are listed.
      def add(starts_on:, ends_on:, keep: [])
        return failure('NOT_A_DENTIST') if @dentist.nil?
        return failure('VALIDATION_ERROR', field: 'endsOn') if starts_on.nil? || ends_on.nil?
        return failure('IN_THE_PAST', field: 'endsOn') if ends_on < Date.current

        save(@dentist.days_off.build(starts_on:, ends_on:, clinic: @clinic), keep)
      end

      # Whether there was such a day off to remove.
      def remove?(id)
        @dentist.present? && @dentist.days_off.where(id:, clinic: @clinic).destroy_all.any?
      end

      private

      def save(day_off, keep)
        return failure('VALIDATION_ERROR', field: 'endsOn') unless day_off.valid?

        DayOff.transaction do
          # A booking under way is finished first and listed, or finds the day
          # closed: never both saved without a word.
          DentistTime.hold(@dentist.id)
          close(day_off, keep)
        end
      end

      def close(day_off, keep)
        affected = visits(day_off.dates)
        if keep != true && (affected.map(&:id) - keep).any?
          return failure(HAS_APPOINTMENTS, affected:)
        end

        day_off.save!
        Result.new(day_off:, error_code: nil, field: nil, affected: [])
      end

      def visits(dates)
        scope = @clinic ? @dentist.appointments.where(clinic: @clinic) : @dentist.appointments
        scope.where(status: %i[pending confirmed], requested_at: Time.current..)
             .where(requested_at: dates.first.beginning_of_day..dates.last.end_of_day)
             .includes(:patient, :clinic).order(:requested_at).to_a
      end

      def failure(code, field: nil, affected: [])
        Result.new(day_off: nil, error_code: code, field:, affected:)
      end
    end
  end
end
