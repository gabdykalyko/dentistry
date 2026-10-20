# frozen_string_literal: true

# What a clinic gets and how it gets onto the site: the link to send after a
# call (docs/supply.md). Public and indexable, like any page a stranger might
# find; the way in is a conversation, with self-registration as the fallback.
class ForClinicsController < ApplicationController
  def show
    @contact = ENV.fetch('SUPPORT_EMAIL', nil).presence
    @page = PageMetadata.build(heading: t('for_clinics.heading'), description: t('for_clinics.meta'), canonical: canonical_url)
  end
end
