# frozen_string_literal: true

module Account
  # «Мои процедуры»: the doctor ticks what they do. Pre-ticked from their
  # specialities until they have answered once (ProcedureChoice).
  class ProceduresController < CabinetController
    before_action :require_dentist

    def show
      @grouped = Service.order(:category, :name).group_by(&:category)
      @chosen = @dentist.dentist_services.pluck(:service_id).to_set
      @priced = priced_service_ids
      cabinet_page(t('cabinet.items.procedures'))
    end

    def update
      @dentist.confirm_procedures!(Array(params[:service_ids]).compact_blank)
      redirect_to account_procedures_path, notice: t('cabinet.saved'), status: :see_other
    end

    private

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to account_doctor_path if current_user && @dentist.nil?
      redirect_to account_path if current_user.nil?
    end

    # What the doctor's clinics have a price for: only those bring patients
    # from a procedure's page. Nil while the doctor is in no clinic.
    def priced_service_ids
      clinics = @dentist.clinic_memberships.active.select(:clinic_id)
      return unless clinics.exists?

      ClinicService.where(clinic_id: clinics).pluck(:service_id).to_set
    end
  end
end
