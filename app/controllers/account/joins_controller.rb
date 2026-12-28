# frozen_string_literal: true

module Account
  # The link a clinic sends a dentist: «we are on StomDoc, join our team». It
  # grants nothing by itself: the dentist sends a request from here and the
  # clinic approves it, as from the clinic's public page.
  class JoinsController < CabinetController
    before_action :find_clinic

    def show
      return render_signed_out if current_user.nil?

      @dentist = current_user.dentist_profile
      @membership = @dentist && @clinic.clinic_memberships.find_by(dentist_profile: @dentist)
      cabinet_page(t('join.heading', clinic: @clinic.bare_name))
    end

    def create
      dentist = current_user&.dentist_profile
      return redirect_to account_join_path(clinic_id: @clinic), status: :see_other if dentist.nil?

      result = Clinics::Services::ClinicMembershipsManager.new.request(clinic: @clinic, dentist_profile: dentist)
      message = result.success? ? { notice: t('join.sent') } : { alert: t('cabinet.failed') }
      redirect_to account_join_path(clinic_id: @clinic), status: :see_other, **message
    end

    private

    def find_clinic
      @clinic = Clinic.approved.find_by(id: params[:clinic_id])
      redirect_to account_path, status: :see_other, alert: t('join.unavailable') if @clinic.nil?
    end

    def render_signed_out
      heading = t('join.heading', clinic: @clinic.bare_name)
      cabinet_page(heading)
      render 'cabinet/signed_out', locals: { heading: }
    end
  end
end
