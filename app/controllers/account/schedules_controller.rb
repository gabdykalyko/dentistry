# frozen_string_literal: true

module Account
  # «Расписание»: the hours each clinic has set for this doctor (read here,
  # set by the clinic) and the days off they mark themselves. The app's
  # `schedule` screen.
  class SchedulesController < CabinetController
    before_action :require_dentist

    def show
      load_schedule
    end

    private

    def load_schedule
      @memberships = @dentist.clinic_memberships.active.includes(:work_schedules, clinic: :opening_hours).order('clinics.name')
      @days_off = @dentist.days_off.upcoming.includes(:clinic)
      cabinet_page(t('cabinet.items.schedule'))
    end

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to account_doctor_path if current_user && @dentist.nil?
      redirect_to account_path if current_user.nil?
    end
  end
end
