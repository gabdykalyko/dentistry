# frozen_string_literal: true

# The terms of use, the consent to processing of personal data, and the form a
# dentist gives a patient before publishing photos of their treatment. Drafts
# until a lawyer has read them (docs/deployment.md); the operator's name comes
# from the environment because there is no legal entity yet. Same shape as the
# privacy policy: sections of points, all in config/locales.
class LegalController < ApplicationController
  DOCUMENTS = %w[terms consent case_consent].freeze

  def show
    @document = DOCUMENTS.include?(params[:document]) ? params[:document] : raise(ActionController::RoutingError, 'Not Found')
    @operator = ENV.fetch('LEGAL_ENTITY_NAME', nil).presence || t('privacy.operator_fallback')
    @contact = ENV.fetch('SUPPORT_EMAIL', nil).presence
    @page = PageMetadata.build(heading: t("#{@document}.heading"), description: t("#{@document}.meta"), canonical: canonical_url)
  end
end
