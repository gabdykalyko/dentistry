# frozen_string_literal: true

module Account
  # The clinic's day: every doctor side by side, or one doctor's week. The
  # administrator keeps the schedule, so this is the first page of a clinic's
  # cabinet. «Мой день» is the same calendar for a doctor: their own visits at
  # every clinic they work in.
  class CalendarsController < CabinetController
    include CalendarAddress

    before_action :require_sign_in
    before_action :find_clinic, if: -> { params[:clinic_id] }
    before_action :find_dentist, unless: -> { params[:clinic_id] || action_name == 'index' }

    # A free moment that was clicked: whose and when. Without a time it is asked
    # for in the form.
    Spot = Data.define(:dentist, :at)

    # The way in: a clinic's admin to their clinic, a doctor to their own day.
    def index
      clinic = current_user.managed_clinics.order(:name).first
      return redirect_to account_clinic_calendar_path(clinic_id: clinic) if clinic

      redirect_to current_user.dentist? ? account_my_day_path : account_path
    end

    def show
      render_calendar
    end

    def mine
      render_calendar
    end

    private

    def render_calendar(status: :ok)
      load_calendar
      load_panel
      # A click in the grid asks only for the panel beside it.
      return render partial: 'account/calendars/panel', status: status if turbo_frame_request?

      cabinet_page(t(@clinic ? 'clinic_calendar.heading' : 'cabinet.items.my_day'))
      render 'account/calendars/show', status:
    end

    def load_calendar
      return @calendar = Appointments::Services::Calendar.for_dentist(@dentist, dates:) if @clinic.nil?

      @clinics = current_user.managed_clinics.order(:name).to_a
      @pending = @clinic.appointments.pending.count
      @calendar = calendar { |dates, dentist_id| Appointments::Services::Calendar.for_clinic(@clinic, dates:, dentist_id:) }
    end

    # What the address asks to open beside the grid, if it is this calendar's.
    def load_panel
      @visit = visits.find_by(id: params[:visit]) if params[:visit].present?
      @busy = busy_times.find_by(id: params[:busy]) if params[:busy].present?
      @spot = asked_spot
      @doctor_day = asked_doctor_day if @clinic
    end

    def asked_doctor_day = @calendar.everyone.find { |dentist| dentist.id == params[:doctor] }

    def asked_spot
      return Spot.new(dentist: asked_dentist, at: asked_time) if asked_dentist && asked_time

      dentist = asked_dentist || first_working if params[:new].present? && entry_allowed?
      Spot.new(dentist:, at: nil) if dentist
    end

    # The first doctor at work that day, from those still in the team.
    def first_working
      team = @clinic.clinic_memberships.active.pluck(:dentist_profile_id)
      @calendar.columns.map(&:dentist).find { |dentist| team.include?(dentist.id) }
    end

    # Whose time is being taken: a working doctor of this clinic, or oneself.
    def asked_dentist
      return @dentist if @clinic.nil?

      @asked_dentist ||= @clinic.clinic_memberships.active.includes(dentist_profile: :user)
                                .find_by(dentist_profile_id: params[:for])&.dentist_profile
    end

    # A wall clock time in Almaty, not before today.
    def asked_time
      time = Time.zone.strptime(params[:at].to_s, '%Y-%m-%dT%H:%M')
      time if time >= Time.current.beginning_of_day
    rescue ArgumentError
      nil
    end

    # Those of another clinic are not to be opened, not even by their address.
    def busy_times
      scope = BusyTime.includes(dentist_profile: :user)
      return scope.where(dentist_profile_id: @dentist.id) if @clinic.nil?

      scope.where(dentist_profile_id: @clinic.clinic_memberships.active.select(:dentist_profile_id), clinic_id: [nil, @clinic.id])
    end

    # Saved: the page underneath is asked again, wherever it stands.
    def saved(notice, at: nil)
      flash[:notice] = notice
      back = calendar_path_with(date: (at&.to_date || date).iso8601, at: nil, for: nil)
      respond_to do |format|
        format.turbo_stream { render turbo_stream: [turbo_stream.update('calendar_panel', ''), turbo_stream.refresh(request_id: nil)] }
        format.html { redirect_to back, status: :see_other }
      end
    end

    # The same panel again, with what is wrong.
    def refused(problem)
      @problem = problem
      render_calendar(status: :unprocessable_content)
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
