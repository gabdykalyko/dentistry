# frozen_string_literal: true

module Account
  # «Расписание»: the hours each clinic has set for this doctor (read here,
  # set by the clinic) and the days off they mark themselves. The app's
  # `schedule` screen.
  class SchedulesController < CabinetController
    before_action :require_dentist

    def show
      @memberships = @dentist.clinic_memberships.active.includes(:clinic, :work_schedules).order('clinics.name')
      @days_off = @dentist.days_off.upcoming
      cabinet_page(t('cabinet.items.schedule'))
    end

    private

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to account_doctor_path if current_user && @dentist.nil?
      redirect_to account_path if current_user.nil?
    end
  end
end
