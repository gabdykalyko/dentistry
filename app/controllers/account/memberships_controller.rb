# frozen_string_literal: true

module Account
  # A clinic's team, from either side: an invited doctor answers the clinic, a
  # clinic's admin answers a doctor who asked to join or takes a doctor off
  # the team. The rules are the app's (ClinicMembershipsManager#respond and
  # #dismiss).
  class MembershipsController < CabinetController
    before_action { redirect_to account_path if current_user.nil? }

    # Inviting a dentist found on the clinic's page.
    def create
      clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      dentist = DentistProfile.approved.find_by(id: params[:dentist_profile_id])
      return redirect_to account_clinics_path, alert: t('cabinet.failed'), status: :see_other if clinic.nil? || dentist.nil?

      result = manager.invite(clinic:, dentist_profile: dentist)
      message = result.success? ? { notice: t('team_search.invited') } : { alert: t('team_search.already') }
      redirect_to account_clinic_path(id: clinic, anchor: 'team'), status: :see_other, **message
    end

    def update
      membership = ClinicMembership.find_by(id: params[:id])
      return redirect_to account_path if membership.nil?

      result = manager.respond(user: current_user, membership:, approve: params[:approve] == '1')
      redirect_back_or_to account_doctor_path, status: :see_other, **message(result)
    end

    # The visit price of one dentist at this clinic, set by the clinic.
    def price
      membership = ClinicMembership.active.where(clinic_id: current_user.managed_clinics.select(:id)).find_by(id: params[:id])
      return redirect_to account_clinics_path, alert: t('cabinet.failed'), status: :see_other if membership.nil?

      amount = TengeAmount.parse(params[:price])
      message = if amount != :invalid && membership.update(consultation_price: amount)
                  { notice: t('cabinet.saved') }
                else
                  { alert: t('cabinet.not_a_price', value: params[:price]) }
                end
      redirect_to account_clinic_path(id: membership.clinic_id, anchor: 'team'), status: :see_other, **message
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
