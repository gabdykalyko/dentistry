# frozen_string_literal: true

# What Rails puts in the document head for a page. Rendered server-side so a
# crawler that never runs the JavaScript still learns what the page is about.
class PageMetadata
  SITE_NAME = 'Dentistry'

  attr_reader :title, :description, :canonical, :noindex

  def self.build(heading:, description:, canonical:, noindex: false)
    new(heading:, description:, canonical:, noindex:)
  end

  def initialize(heading:, description:, canonical:, noindex: false)
    @title = [heading, SITE_NAME].compact.join(' — ')
    @description = description
    @canonical = canonical
    @noindex = noindex
  end
end
