# frozen_string_literal: true

module Account
  # An answer to whoever is waiting: an invited doctor answers the clinic, a
  # clinic's admin answers a doctor who asked to join. The rules are the
  # app's (ClinicMembershipsManager#respond).
  class MembershipsController < CabinetController
    def update
      membership = ClinicMembership.find_by(id: params[:id])
      return redirect_to account_path if current_user.nil? || membership.nil?

      result = Clinics::Services::ClinicMembershipsManager.new.respond(user: current_user, membership:,
                                                                       approve: params[:approve] == '1')
      message = result.success? ? { notice: t('cabinet.saved') } : { alert: t('cabinet.failed') }
      redirect_back_or_to account_doctor_path, status: :see_other, **message
    end
  end
end
