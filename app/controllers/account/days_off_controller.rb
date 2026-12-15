# frozen_string_literal: true

module Account
  # Marking and unmarking days off, through Dentists::Services::DaysOff like
  # the app's AddDayOff and RemoveDayOff.
  class DaysOffController < CabinetController
    def create
      return redirect_to account_path if current_user.nil?

      result = Dentists::Services::DaysOff.new(current_user.dentist_profile).add(starts_on: date(:starts_on), ends_on: date(:ends_on))
      message = if result.success?
                  { notice: t('cabinet.saved') }
                else
                  { alert: t("schedule.errors.#{result.error_code}", default: t('cabinet.failed')) }
                end
      redirect_to account_schedule_path, status: :see_other, **message
    end

    def destroy
      return redirect_to account_path if current_user.nil?

      Dentists::Services::DaysOff.new(current_user.dentist_profile).remove?(params[:id])
      redirect_to account_schedule_path, status: :see_other
    end

    private

    # The second date may be left empty: then it is one day.
    def date(key)
      value = params.dig(:day_off, key).presence || (key == :ends_on && params.dig(:day_off, :starts_on))
      Date.iso8601(value.to_s)
    rescue Date::Error
      nil
    end
  end
end
