# frozen_string_literal: true

module Account
  # «Перенести» in the calendar's panel: another day, time or length.
  class VisitMovesController < CalendarsController
    def update
      visit = visits.find_by(id: params[:visit])
      return redirect_to calendar_path_with, alert: t('visits.not_found'), status: :see_other if visit.nil?

      result = move(visit)
      return saved(t(notice_for(visit)), at: starts_at) if result.success?

      params[:move] = '1'
      refused(t("clinic_calendar.move_errors.#{result.error}"))
    end

    private

    def move(visit)
      Appointments::Services::VisitMove.new(user: current_user, appointment: visit, starts_at:, minutes: params[:minutes].to_i).call
    end

    def notice_for(visit)
      return 'clinic_calendar.length_saved' unless visit.saved_change_to_requested_at?

      visit.patient&.telegram_id ? 'clinic_calendar.moved' : 'clinic_calendar.moved_silently'
    end

    def starts_at
      Time.zone.strptime("#{params[:to]} #{params[:time]}", '%Y-%m-%d %H:%M')
    rescue ArgumentError
      nil
    end
  end
end
