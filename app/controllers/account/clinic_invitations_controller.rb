# frozen_string_literal: true

module Account
  # The page an invitation link opens: which clinic invites you to run it, and
  # «Принять» / «Отказаться». Signed out, the page offers the sign-in, which
  # reloads it. The rules are Clinics::Services::AdminRights's.
  class ClinicInvitationsController < CabinetController
    # The address carries the invitation's secret: do not pass it on to
    # whatever the page links to.
    before_action { response.headers['Referrer-Policy'] = 'no-referrer' }
    before_action :require_user, except: :show

    def show
      @invitation = ClinicAdminInvitation.for_token(params[:token])
      cabinet_page(t('clinic_admins.invitation.heading'))
      return render 'cabinet/signed_out', locals: { heading: t('clinic_admins.invitation.heading') } if current_user.nil?

      @problem = problem
    end

    def accept
      result = rights.accept(params[:token])
      if result.success?
        redirect_to account_clinic_path(id: result.admin.clinic_id), notice: t('clinic_admins.accepted'), status: :see_other
      else
        redirect_to account_clinic_invitation_path(token: params[:token]), status: :see_other
      end
    end

    def decline
      rights.decline(params[:token])
      redirect_to account_path, notice: t('clinic_admins.declined'), status: :see_other
    end

    private

    def rights
      Clinics::Services::AdminRights.new(current_user)
    end

    def require_user
      redirect_to account_clinic_invitation_path(token: params[:token]), status: :see_other if current_user.nil?
    end

    # Why it cannot be accepted, if it cannot.
    def problem
      return 'INVITATION_NOT_FOUND' if @invitation.nil?
      return 'ALREADY_ADMIN' if current_user.can_manage_clinic?(@invitation.clinic)
      return 'INVITATION_USED' if @invitation.accepted? || @invitation.revoked?
      return 'INVITATION_EXPIRED' if @invitation.expired?

      'INVITATION_NOT_FOR_YOU' unless @invitation.meant_for?(current_user)
    end
  end
end
