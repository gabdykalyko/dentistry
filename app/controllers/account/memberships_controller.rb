# frozen_string_literal: true

module Account
  # A clinic's team, from either side: an invited doctor answers the clinic, a
  # clinic's admin answers a doctor who asked to join or takes a doctor off
  # the team. The rules are the app's (ClinicMembershipsManager#respond and
  # #dismiss).
  class MembershipsController < CabinetController
    before_action { redirect_to account_path if current_user.nil? }

    def update
      membership = ClinicMembership.find_by(id: params[:id])
      return redirect_to account_path if membership.nil?

      result = manager.respond(user: current_user, membership:, approve: params[:approve] == '1')
      redirect_back_or_to account_doctor_path, status: :see_other, **message(result)
    end

    def destroy
      membership = ClinicMembership.find_by(id: params[:id])
      result = manager.dismiss(user: current_user, membership:)
      back = result.success? ? account_clinic_path(id: membership.clinic_id) : account_clinics_path
      redirect_to back, status: :see_other, **message(result)
    end

    private

    def manager
      Clinics::Services::ClinicMembershipsManager.new
    end

    def message(result)
      result.success? ? { notice: t('cabinet.saved') } : { alert: t('cabinet.failed') }
    end
  end
end
