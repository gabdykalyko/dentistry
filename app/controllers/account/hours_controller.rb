# frozen_string_literal: true

module Account
  # The clinic's opening hours, and (with a membership) one doctor's working
  # hours there: the times patients can book. Only the clinic's owner and admins.
  class HoursController < CabinetController
    before_action :find_clinic
    before_action :find_membership

    def show
      @days = saved_days
      @version = current_version
      prefill_from_clinic if @membership && @days.empty?
      build_page
    end

    def update
      week = Clinics::Services::WeekHours.new(params[:week]&.to_unsafe_h, half_hours: @membership.present?)
      @days = week.days
      # Kept through every re-render: it says what this form was filled from.
      @version = params[:version].presence || current_version
      return copy_monday if params[:copy_monday]
      return refuse_stale if @version != current_version
      return refuse(invalid_days: week.invalid_days) unless week.valid?

      save(week)
    end

    private

    # Visits left outside the new hours have to be seen first.
    def save(week)
      affected = outside(week)
      return refuse(affected:) if affected.any? && params[:confirm] != fingerprint(affected)

      return refuse_stale unless week.save_unless_changed!(@membership || @clinic, records, seen: @version, **columns)

      redirect_to account_clinic_path(id: @clinic, anchor: @membership ? 'team' : 'hours'),
                  notice: t('cabinet.saved'), status: :see_other
    end

    # A doctor left with no hours of their own is booked into the clinic's.
    def outside(week)
      return week.outside(upcoming) unless @membership && week.days.values.all?(&:empty?)

      opening = @clinic.opening_hours.to_a
      return [] if opening.empty?

      upcoming.reject { |visit| opening.any? { |hours| hours.weekday == visit.requested_at.wday && hours.covers?(visit.requested_at) } }
    end

    def saved_days
      records.to_a.group_by(&:weekday).transform_values do |rows|
        rows.map { |row| [row[columns[:from]], row[columns[:to]]].map { |time| time.strftime('%H:%M') } }.sort
      end
    end

    def current_version
      Clinics::Services::WeekHours.version(records.to_a, **columns)
    end

    # Nothing typed is lost: the form comes back as sent, with what is saved now
    # shown beside it, and the next save is made knowing that.
    def refuse_stale
      @saved = records.in_order.group_by(&:weekday)
      @version = current_version
      refuse
    end

    def find_clinic
      return redirect_to account_clinics_path if current_user.nil?

      @clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      redirect_to account_clinics_path, status: :see_other if @clinic.nil?
    end

    def find_membership
      return if params[:id].blank?

      @membership = @clinic.clinic_memberships.active.find_by(id: params[:id])
      redirect_to account_clinic_path(id: @clinic), status: :see_other if @membership.nil?
    end

    def records
      @membership ? @membership.work_schedules : @clinic.opening_hours
    end

    def columns
      @membership ? { from: :starts_at, to: :ends_at } : { from: :opens_at, to: :closes_at }
    end

    # The visits still to come that these hours are about.
    def upcoming
      scope = Appointment.where(clinic_id: @clinic.id, status: %i[pending confirmed], requested_at: Time.current..)
      scope = scope.where(dentist_profile_id: @membership.dentist_profile_id) if @membership
      scope.includes(:patient, dentist_profile: :user).order(:requested_at).to_a
    end

    # «Сохранить всё равно» is about the visits that were listed: if the list
    # has changed since (other hours, a new request), it is shown again.
    def fingerprint(appointments)
      appointments.map(&:id).sort.join(',')
    end

    def refuse(invalid_days: [], affected: [])
      @invalid_days = invalid_days
      @affected = affected
      @confirm = fingerprint(affected)
      build_page
      render :show, status: :unprocessable_content
    end

    def copy_monday
      (2..5).each { |weekday| @days[weekday] = @days[1] }
      @copied = true
      build_page
      render :show, status: :unprocessable_content
    end

    # A doctor with no hours yet starts from the clinic's, to check and save.
    def prefill_from_clinic
      @days, @rounded_days = Clinics::Services::WeekHours.on_the_half_hour(@clinic.opening_hours.in_order)
      @prefilled = @days.values.any?(&:present?)
    end

    def build_page
      cabinet_page(heading)
    end

    def heading
      @heading = if @membership
                   t('hours.doctor_heading', name: @membership.dentist_profile.user.full_name)
                 else
                   t('hours.clinic_heading')
                 end
    end
  end
end
