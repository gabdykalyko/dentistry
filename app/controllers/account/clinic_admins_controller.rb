# frozen_string_literal: true

module Account
  # A clinic's admins from its page: invite one (a link to share, optionally
  # for one Telegram @username), revoke an invitation, take an admin off or
  # leave, make an admin an owner. Every check is ClinicPolicy's, through
  # Clinics::Services::AdminRights; anyone else is sent back to their clinics.
  class ClinicAdminsController < CabinetController
    before_action { redirect_to account_clinics_path, status: :see_other if current_user.nil? }
    before_action :find_clinic

    def invite
      result = rights.invite(clinic: @clinic, telegram_username: params[:telegram_username].presence,
                             link: ->(token) { account_clinic_invitation_url(token:) })
      return answer(result) unless result.success?

      flash[:invite_link] = account_clinic_invitation_url(token: result.invitation.token)
      redirect_to account_clinic_path(id: @clinic, anchor: 'admins'), status: :see_other
    end

    def revoke
      answer(rights.revoke_invitation(@clinic.clinic_admin_invitations.find_by(id: params[:id])))
    end

    def destroy
      admin = @clinic.clinic_admins.find_by(id: params[:id])
      result = rights.remove(admin)
      # Someone who has just left has no clinic page to go back to.
      if result.success? && admin.user_id == current_user.id
        return redirect_to account_clinics_path, notice: t('clinic_admins.left'),
                                                 status: :see_other
      end

      answer(result)
    end

    def make_owner
      answer(rights.make_owner(@clinic.clinic_admins.find_by(id: params[:id])))
    end

    private

    def rights
      Clinics::Services::AdminRights.new(current_user)
    end

    # Only a clinic this person runs; for anyone else it does not exist.
    def find_clinic
      @clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      redirect_to account_clinics_path, alert: t('cabinet.failed'), status: :see_other if @clinic.nil?
    end

    def answer(result)
      message = if result.success?
                  { notice: t('cabinet.saved') }
                else
                  { alert: t("clinic_admins.errors.#{result.error_code}",
                             default: t('cabinet.failed')) }
                end
      redirect_to account_clinic_path(id: @clinic, anchor: 'admins'), status: :see_other, **message
    end
  end
end
