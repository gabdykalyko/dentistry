# frozen_string_literal: true

module Account
  # A clinic's logo and photos: upload and remove, plain multipart forms.
  class ClinicImagesController < CabinetController
    before_action :find_clinic

    def create
      result = images.add(logo: params[:logo], photos: params[:photos])
      message = result == :saved ? { notice: t('cabinet.saved') } : { alert: t("my_clinics.images.#{result}", count: max) }
      back(**message)
    end

    def destroy
      images.remove(params[:id])
      back(notice: t('cabinet.saved'))
    end

    private

    def max = Clinics::Services::ClinicImages::MAX_PHOTOS

    def images
      Clinics::Services::ClinicImages.new(@clinic)
    end

    def find_clinic
      return redirect_to account_clinics_path if current_user.nil?

      @clinic = current_user.managed_clinics.find_by(id: params[:clinic_id])
      redirect_to account_clinics_path, status: :see_other if @clinic.nil?
    end

    def back(**)
      redirect_to account_clinic_path(id: @clinic, anchor: 'images'), status: :see_other, **
    end
  end
end
