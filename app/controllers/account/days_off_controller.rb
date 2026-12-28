# frozen_string_literal: true

module Account
  # Marking and unmarking days off, through Dentists::Services::DaysOff like
  # the app's AddDayOff and RemoveDayOff. Dates with visits already on them are
  # listed on the schedule page and need a second «yes».
  class DaysOffController < SchedulesController
    def create
      result = Dentists::Services::DaysOff.new(@dentist)
                                          .add(starts_on: date(:starts_on), ends_on: date(:ends_on),
                                               keep: params[:confirm].to_s.split(','))
      return ask(result.affected) if result.affected.any?

      message = if result.success?
                  { notice: t('cabinet.saved') }
                else
                  { alert: t("schedule.errors.#{result.error_code}", default: t('cabinet.failed')) }
                end
      redirect_to account_schedule_path, status: :see_other, **message
    end

    def destroy
      Dentists::Services::DaysOff.new(@dentist).remove?(params[:id])
      redirect_to account_schedule_path, status: :see_other
    end

    private

    def ask(affected)
      @affected = affected
      @asked = [date(:starts_on), date(:ends_on)]
      load_schedule
      render 'account/schedules/show', status: :unprocessable_content
    end

    # The second date may be left empty: then it is one day.
    def date(key)
      value = params.dig(:day_off, key).presence || (key == :ends_on && params.dig(:day_off, :starts_on))
      Date.iso8601(value.to_s)
    rescue Date::Error
      nil
    end
  end
end
