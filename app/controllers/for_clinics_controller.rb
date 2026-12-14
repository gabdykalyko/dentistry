# frozen_string_literal: true

# What a clinic gets and how it gets onto the site: the link to send after a
# call (docs/supply.md). Public and indexable, like any page a stranger might
# find; the way in is a conversation, with self-registration as the fallback.
class ForClinicsController < ApplicationController
  def show
    @contact = ENV.fetch('SUPPORT_EMAIL', nil).presence
    # The number clinics can write to, the way they write to everyone else.
    # Only a number that normalises to +7XXXXXXXXXX counts.
    whatsapp = WhatsappContact.normalize(ENV.fetch('SUPPORT_WHATSAPP', nil))
    @whatsapp = whatsapp if whatsapp&.match?(WhatsappContact::FORMAT)
    @page = PageMetadata.build(heading: t('for_clinics.heading'), description: t('for_clinics.meta'), canonical: canonical_url)
  end
end
