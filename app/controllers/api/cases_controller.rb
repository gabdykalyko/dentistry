# frozen_string_literal: true

module Api
  # Clinical cases from the app: a multipart POST with the photos, signed with
  # the Bearer token. Not GraphQL: files are the one thing that is simpler as an
  # ordinary upload, and the rules live in CaseSubmission, shared with the web
  # form, so both paths clean photos, demand consent and moderate the same way.
  #
  # An ActionController::API, so no cookie session and no CSRF: the token is
  # the only way in.
  class CasesController < ActionController::API
    before_action :authenticate_dentist

    def create
      I18n.with_locale(locale) do
        submission = Dentists::Services::CaseSubmission.new(
          dentist: @dentist, attributes: case_attributes, photos: photo_rows,
          consent: ActiveModel::Type::Boolean.new.cast(params[:consent])
        )

        if submission.save
          render json: { id: submission.dentist_case.id, status: submission.dentist_case.status }, status: :created
        else
          render json: { errors: submission.dentist_case.errors.full_messages }, status: :unprocessable_content
        end
      end
    end

    private

    def authenticate_dentist
      # The token only: Warden would hand back a cookie session first, and this
      # controller has no CSRF protection to make that safe.
      user = Auth::Services::AccessTokens.user_for(
        Auth::Services::AccessTokens.from_authorization_header(request.headers['Authorization'])
      )
      @dentist = user&.dentist_profile
      return if @dentist

      render json: { error: user ? 'FORBIDDEN' : 'UNAUTHENTICATED' }, status: user ? :forbidden : :unauthorized
    end

    def case_attributes
      params.fetch(:case, {}).permit(*Dentists::Services::CaseSubmission::FIELDS)
    end

    def photo_rows
      rows = params[:photos]
      return [] unless rows.respond_to?(:each_pair)

      rows.each_pair.sort_by { |key, _row| key.to_i }.map { |_key, row| row.permit(:stage, :view, :image) }
    end

    def locale
      %w[ru kk].include?(params[:locale]) ? params[:locale] : :ru
    end
  end
end
