# frozen_string_literal: true

module Account
  # The clinic closing a day (or a few) for its doctor, from the calendar.
  # Visits already on those days are listed and need a second «yes», as when the
  # doctor does it (Dentists::Services::DaysOff).
  class ClinicDaysOffController < CalendarsController
    def create
      return redirect_to calendar_path_with, status: :see_other if asked_dentist.nil?

      result = close_days
      return saved(t('clinic_calendar.day_closed')) if result.success?

      @affected = result.affected
      params[:doctor] = asked_dentist.id
      refused(@affected.any? ? nil : t("schedule.errors.#{result.error_code}", default: t('cabinet.failed')))
    end

    def destroy
      service.remove?(params[:id]) if asked_dentist
      redirect_to calendar_path_with, status: :see_other
    end

    private

    def close_days
      from = parse(:starts_on)
      service.add(starts_on: from, ends_on: parse(:ends_on) || from, keep: params[:confirm].to_s.split(','))
    end

    def service = Dentists::Services::DaysOff.new(asked_dentist, clinic: @clinic)

    def parse(key)
      Date.iso8601(params[key].to_s)
    rescue Date::Error
      nil
    end
  end
end
