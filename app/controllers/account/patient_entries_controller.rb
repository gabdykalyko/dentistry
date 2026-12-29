# frozen_string_literal: true

module Account
  # Writing a patient in by hand, for the clinic's owner and admins only.
  class PatientEntriesController < CalendarsController
    before_action { head :forbidden unless @clinic && Appointments::Services::PatientEntry.allowed?(@clinic) }

    def create
      membership = @clinic.clinic_memberships.active.find_by(dentist_profile_id: params[:for])
      return redirect_to calendar_path_with, status: :see_other if membership.nil?

      result = enter(membership)
      return saved(t('clinic_calendar.entered', time: l(starts_at, format: :hour)), at: starts_at) if result.success?

      @errors = result.errors
      refused(nil)
    end

    # A POST though it changes nothing: a phone must not stand in an address,
    # where every log keeps it.
    def known
      @patients = Appointments::Services::KnownPatients.by_phone(@clinic, params[:guest_phone])
      render partial: 'account/calendars/known_patients', locals: { patients: @patients }
    end

    private

    def enter(membership)
      Appointments::Services::PatientEntry.new(user: current_user, membership:)
                                          .call(starts_at:, minutes: params[:minutes].to_i, name: params[:guest_name],
                                                phone: params[:guest_phone], service_id: params[:service_id])
    end

    def starts_at
      @starts_at ||= chosen_start || Time.zone.strptime("#{params[:to]} #{params[:time]}", '%Y-%m-%d %H:%M')
    rescue ArgumentError
      nil
    end
  end
end
