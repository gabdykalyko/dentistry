# frozen_string_literal: true

module Account
  # «Занято» and one-off breaks in the calendar: an administrator for a doctor of
  # their clinic, a doctor for themselves.
  class BusyTimesController < CalendarsController
    LENGTHS = [30, 60, 90, 120, 180, 240].freeze

    def create
      return redirect_to calendar_path_with, status: :see_other if asked_dentist.nil? || asked_time.nil?

      busy = asked_busy_time
      return refused(t('clinic_calendar.end_before_start')) unless busy.ends_at > busy.starts_at
      return saved(t('clinic_calendar.time_closed'), at: asked_time) if saved?(busy)

      refused(t('clinic_calendar.taken'))
    end

    def destroy
      busy = busy_times.find_by(id: params[:id])
      return redirect_to calendar_path_with, status: :see_other if busy.nil? || (@clinic && !busy.managed_by?(@clinic))

      busy.destroy!
      flash[:notice] = t('clinic_calendar.time_freed')
      redirect_to calendar_path_with(date: busy.starts_at.to_date.iso8601), status: :see_other
    end

    private

    # Until a time (chosen inside a free stretch) or for a length.
    def asked_busy_time
      kind = params[:kind] == 'break' ? 'break' : 'busy'
      minutes = LENGTHS.include?(params[:minutes].to_i) ? params[:minutes].to_i : LENGTHS.first
      finish = minutes_param(:finish)
      ends_at = finish ? asked_time.beginning_of_day + finish.minutes : chosen_start + minutes.minutes
      BusyTime.new(dentist_profile: asked_dentist, clinic: @clinic, kind:, starts_at: chosen_start, ends_at:)
    end

    # Two «занято» at the same moment: the second is refused by the database.
    def saved?(busy)
      BusyTime.transaction(requires_new: true) { busy.save }
    rescue ActiveRecord::ExclusionViolation
      false
    end
  end
end
