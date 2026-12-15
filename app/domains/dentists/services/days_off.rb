# frozen_string_literal: true

module Dentists
  module Services
    # "Не принимаю с … по …": the dates stop offering free times at once, on
    # the site and in the app. Requests already made for those dates are not
    # touched: the clinic answers them like any other. AddDayOff,
    # RemoveDayOff and Account::DaysOffController call it.
    class DaysOff
      Result = Data.define(:day_off, :error_code, :field) do
        def success? = error_code.nil?
      end

      def initialize(dentist_profile)
        @dentist = dentist_profile
      end

      def add(starts_on:, ends_on:)
        return failure('NOT_A_DENTIST') if @dentist.nil?
        return failure('VALIDATION_ERROR', field: 'endsOn') if starts_on.nil? || ends_on.nil?
        return failure('IN_THE_PAST', field: 'endsOn') if ends_on < Date.current

        day_off = @dentist.days_off.create(starts_on:, ends_on:)
        return Result.new(day_off:, error_code: nil, field: nil) if day_off.persisted?

        failure('VALIDATION_ERROR', field: 'endsOn')
      end

      # Whether there was such a day off to remove.
      def remove?(id)
        @dentist.present? && @dentist.days_off.where(id:).delete_all.positive?
      end

      private

      def failure(code, field: nil)
        Result.new(day_off: nil, error_code: code, field:)
      end
    end
  end
end
