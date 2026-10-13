# frozen_string_literal: true

# The privacy policy the stores require and patients are owed. What it says is
# what the code does; who the operator is and where to write come from the
# environment, because they are not decided yet. A lawyer reads it before
# launch (docs/deployment.md).
class PrivacyController < ApplicationController
  def show
    @operator = ENV.fetch('LEGAL_ENTITY_NAME', nil).presence
    @contact = ENV.fetch('SUPPORT_EMAIL', nil).presence
    @page = PageMetadata.build(heading: t('privacy.heading'), description: t('privacy.meta'), canonical: canonical_url)
  end
end
