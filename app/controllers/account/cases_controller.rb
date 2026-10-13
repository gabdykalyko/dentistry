# frozen_string_literal: true

module Account
  # A dentist's own clinical cases: the list, the upload form, and removal. A
  # removed case is gone, which is also how a patient's withdrawn consent is
  # honoured: the dentist deletes it.
  class CasesController < ApplicationController
    before_action :require_dentist

    # The upload form's rows, pre-filled in matching pairs so that the natural
    # way to fill it in is the comparable way. Any row can be changed or left
    # empty; at least one before and one after are required.
    FORM_ROWS = [
      %w[before front], %w[after front], %w[before right], %w[after right],
      %w[before left], %w[after left], %w[during front], %w[before upper],
      %w[after upper], %w[before lower], %w[after lower], %w[during other]
    ].freeze

    def index
      @cases = @dentist.dentist_cases.includes(:service, photos: { image_attachment: :blob })
                       .order(created_at: :desc)
      @trusted = DentistCase.initial_status_for(@dentist) == :approved
      @page = private_page(t('account.cases.index.heading'))
    end

    def new
      @case = @dentist.dentist_cases.build
      load_form
    end

    def create
      @case = @dentist.dentist_cases.build(case_params)
      @case.status = DentistCase.initial_status_for(@dentist)
      @case.consent_confirmed_at = Time.current if params.dig(:dentist_case, :consent) == '1'
      attach_photos

      if @case.save(context: :submission)
        redirect_to account_cases_path, notice: t("account.cases.created.#{@case.status}")
      else
        load_form
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      @dentist.dentist_cases.find(params.expect(:id)).destroy!
      redirect_to account_cases_path, notice: t('account.cases.destroyed')
    end

    private

    def require_dentist
      @dentist = current_user&.dentist_profile
      redirect_to root_path, alert: t('account.cases.dentists_only') unless @dentist
    end

    def load_form
      @services = Service.order(:category, :name)
      @page = private_page(t('account.cases.new.heading'))
    end

    def private_page(heading)
      PageMetadata.build(heading:, description: heading, canonical: canonical_url, noindex: true)
    end

    def case_params
      params.expect(dentist_case: %i[title description service_id visits_count price_from price_to completed_at])
    end

    # Each row of the form is one photo with its stage and view. Photos are
    # cleaned before Active Storage sees them: the original a phone produces
    # carries GPS coordinates, and an original is what gets stored.
    def attach_photos
      rows = params.dig(:dentist_case, :photos)
      return unless rows.respond_to?(:each_pair)

      rows.each_pair.with_index do |(_key, row), position|
        upload = row[:image]
        next unless upload.respond_to?(:tempfile)

        photo = @case.photos.build(stage: row[:stage], view: row[:view], position:)
        photo.image.attach(Dentists::Services::CasePhoto.prepare(upload))
      end
    end
  end
end
