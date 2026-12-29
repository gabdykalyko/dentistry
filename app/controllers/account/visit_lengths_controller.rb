# frozen_string_literal: true

module Account
  # «Длительность приёма»: how long each of a doctor's procedures takes at this
  # clinic. Only the clinic's owner and admins, like the doctor's hours.
  class VisitLengthsController < CabinetController
    before_action :find_membership

    def show
      @lengths = @membership.visit_lengths.pluck(:service_id, :minutes).to_h
      @heading = t('visit_lengths.heading', name: @membership.dentist_profile.user.full_name)
      cabinet_page(@heading)
    end

    # Half an hour is no row at all: that is what an unset one means.
    def update
      asked = params.fetch(:minutes, {}).permit(*@services.map(&:id)).to_h
      @membership.with_lock do
        @services.each do |service|
          minutes = asked[service.id].to_i
          next unless VisitLength::CHOICES.include?(minutes)

          length = @membership.visit_lengths.find_or_initialize_by(service:)
          minutes == VisitLength::DEFAULT ? length.destroy! : length.update!(minutes:)
        end
      end
      redirect_to account_clinic_path(id: @clinic, anchor: 'team'), notice: t('cabinet.saved'), status: :see_other
    end

    private

    def find_membership
      return redirect_to account_clinics_path if current_user.nil?

      @clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      return redirect_to account_clinics_path, status: :see_other if @clinic.nil?

      @membership = @clinic.clinic_memberships.active.find_by(id: params[:id])
      return redirect_to account_clinic_path(id: @clinic), status: :see_other if @membership.nil?

      @services = @membership.dentist_profile.services.sort_by(&:title)
    end
  end
end
