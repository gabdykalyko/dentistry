# frozen_string_literal: true

module Account
  # What a patient compares dentists by, beyond the bio: education, courses
  # and certificates, the languages of the appointment, whether they see
  # children, and their own WhatsApp if they answer patients themselves. A
  # plain form like the photo page; staff can edit the same fields in the
  # panel. Saving does not send the profile back to moderation, like the rest
  # of the profile's everyday edits.
  class DetailsController < ApplicationController
    before_action :require_dentist

    def show
      build_page
    end

    def update
      if @dentist.update(details_params)
        redirect_to account_details_path, notice: t('account.details.saved')
      else
        build_page
        render :show, status: :unprocessable_content
      end
    end

    private

    def details_params
      params.expect(dentist_profile: [:education, :qualifications, :accepts_children, :whatsapp, { languages: [] }])
    end

    def build_page
      @page = PageMetadata.build(heading: t('account.details.heading'), description: t('account.details.heading'),
                                 canonical: canonical_url, noindex: true)
    end

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to root_path, alert: t('account.cases.dentists_only') unless @dentist
    end
  end
end
