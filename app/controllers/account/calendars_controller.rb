# frozen_string_literal: true

module Account
  # The clinic's day: every doctor side by side, or one doctor's week. The
  # administrator keeps the schedule, so this is the first page of a clinic's
  # cabinet. «Мой день» is the same calendar for a doctor: their own visits at
  # every clinic they work in.
  class CalendarsController < CabinetController
    # How far a date in the address may be: a typo must not build the year 9999.
    REACH = 1.year

    before_action :require_sign_in
    before_action :find_clinic, only: :show
    before_action :find_dentist, only: :mine

    # The way in: a clinic's admin to their clinic, a doctor to their own day.
    def index
      clinic = current_user.managed_clinics.order(:name).first
      return redirect_to account_clinic_calendar_path(clinic_id: clinic) if clinic

      redirect_to current_user.dentist? ? account_my_day_path : account_path
    end

    def show
      @clinics = current_user.managed_clinics.order(:name).to_a
      @calendar = calendar { |dates, dentist_id| Appointments::Services::Calendar.for_clinic(@clinic, dates:, dentist_id:) }
      @pending = @clinic.appointments.pending.count
      render_calendar(t('clinic_calendar.heading'))
    end

    def mine
      @calendar = Appointments::Services::Calendar.for_dentist(@dentist, dates:)
      render_calendar(t('cabinet.items.my_day'))
    end

    private

    def render_calendar(heading)
      @visit = visits.find_by(id: params[:visit]) if params[:visit].present?
      # A click in the grid asks only for the panel beside it.
      return render partial: 'account/calendars/panel' if turbo_frame_request?

      cabinet_page(heading)
      render :show
    end

    def visits
      scope = @clinic ? @clinic.appointments : @dentist.appointments
      scope.includes(:patient, :clinic, dentist_profile: :user)
    end

    # A week is one doctor's. Which one, the page has to know before it can ask
    # for their columns; a day has them all.
    def calendar
      everyone = yield(dates, nil).everyone
      @chosen = everyone.find { |dentist| dentist.id == params[:dentist] }
      return yield(dates, nil) unless week?

      @chosen ||= everyone.first
      yield(dates, @chosen&.id)
    end

    helper_method def week? = params[:view] == 'week'

    helper_method def date
      @date ||= begin
        Date.iso8601(params[:date].to_s).clamp(Date.current - REACH, Date.current + REACH)
      rescue Date::Error
        Date.current
      end
    end

    def dates = week? ? date.all_week.to_a : [date]

    # This calendar with something changed: another day, doctor, view or panel.
    helper_method def calendar_path_with(**changes)
      query = { date: params[:date] && date.iso8601, view: params[:view].presence,
                dentist: params[:dentist].presence }.merge(changes).compact
      @clinic ? account_clinic_calendar_path(clinic_id: @clinic, **query) : account_my_day_path(**query)
    end

    # A refresh says only that something changed; each page asks again for
    # itself. A doctor's stream covers their visits at other clinics too.
    helper_method def calendar_streams
      dentists = @calendar.everyone.map { |dentist| [dentist, :requests] }
      @clinic ? [[@clinic, :requests], *dentists] : dentists
    end

    def require_sign_in
      redirect_to account_path if current_user.nil?
    end

    def find_clinic
      @clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      redirect_to account_calendar_path, status: :see_other if @clinic.nil?
    end

    def find_dentist
      @dentist = current_user.dentist_profile
      redirect_to account_path, status: :see_other if @dentist.nil?
    end
  end
end
