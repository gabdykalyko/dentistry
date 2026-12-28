# frozen_string_literal: true

module Account
  # The clinic's opening hours, and (with a membership) one doctor's working
  # hours there: the times patients can book. Only the clinic's owner and admins.
  class HoursController < CabinetController
    before_action :find_clinic
    before_action :find_membership

    def show
      @days = records.to_a.group_by(&:weekday).transform_values do |rows|
        rows.map { |row| [row.public_send(columns[:from]), row.public_send(columns[:to])].map { |time| time.strftime('%H:%M') } }.sort
      end
      prefill_from_clinic if @membership && @days.empty?
      build_page
    end

    def update
      week = Clinics::Services::WeekHours.new(params[:week]&.to_unsafe_h, half_hours: @membership.present?)
      @days = week.days
      return copy_monday if params[:copy_monday]
      return refuse(invalid_days: week.invalid_days) unless week.valid?

      save(week)
    end

    private

    # Visits left outside the new hours have to be seen first.
    def save(week)
      affected = week.outside(upcoming)
      return refuse(affected:) if affected.any? && params[:confirm] != fingerprint(affected)

      week.save!(records, **columns)
      redirect_to account_clinic_path(id: @clinic, anchor: @membership ? 'team' : 'hours'),
                  notice: t('cabinet.saved'), status: :see_other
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
      build_page
      render :show, status: :unprocessable_content
    end

    # A doctor with no hours yet starts from the clinic's, to check and save.
    def prefill_from_clinic
      @days = @clinic.opening_hours.in_order.group_by(&:weekday).transform_values do |rows|
        rows.map { |row| [row.opens_at.strftime('%H:%M'), row.closes_at.strftime('%H:%M')] }
            .select { |pair| pair.all? { |time| time.end_with?(':00', ':30') } }
      end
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
