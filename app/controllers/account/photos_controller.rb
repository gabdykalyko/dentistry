# frozen_string_literal: true

module Account
  # A dentist's portrait: upload, replace, remove. A plain multipart form like
  # the cases page, so it works without the React account area. The cleaning
  # and the square crop happen in DentistProfile#photo=.
  class PhotosController < ApplicationController
    before_action :require_dentist

    def show
      @page = PageMetadata.build(heading: t('account.photo.heading'), description: t('account.photo.heading'),
                                 canonical: canonical_url, noindex: true)
    end

    def update
      upload = params.dig(:dentist_profile, :photo)
      return redirect_to account_photo_path, alert: t('account.photo.missing') if upload.blank?

      @dentist.photo = upload
      if @dentist.save
        redirect_to account_photo_path, notice: t('account.photo.saved')
      else
        redirect_to account_photo_path, alert: @dentist.errors.full_messages_for(:photo).to_sentence
      end
    end

    def destroy
      @dentist.photo.purge
      redirect_to account_photo_path, notice: t('account.photo.removed')
    end

    private

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to root_path, alert: t('account.cases.dentists_only') unless @dentist
    end
  end
end
