# frozen_string_literal: true

# What Rails puts in the document head for a page. Rendered server-side so a
# crawler that never runs the JavaScript still learns what the page is about,
# and a link pasted into a chat unfurls with a title, a line and a picture.
#
# - image: an absolute URL for Open Graph and Twitter cards; nil means the
#   site's default picture.
# - og_type: "website", "profile" (a dentist) or "article" (the journal).
# - alternates: the page in other languages, { locale => url }; nil means "the
#   same address in every public language", which is true of most pages.
class PageMetadata
  SITE_NAME = 'StomDoc'
  # Search results cut a description at about this many characters.
  DESCRIPTION_LIMIT = 160

  attr_reader :title, :description, :canonical, :noindex, :image, :og_type, :alternates

  def self.build(heading:, description:, canonical:, noindex: false, **)
    new(heading:, description:, canonical:, noindex:, **)
  end

  def initialize(heading:, description:, canonical:, noindex: false, image: nil, og_type: 'website', alternates: nil)
    @title = [heading, SITE_NAME].compact.join(' — ')
    @description = description.to_s.squish.truncate(DESCRIPTION_LIMIT, separator: ' ', omission: '…')
    @canonical = canonical
    @noindex = noindex
    @image = image
    @og_type = og_type
    @alternates = alternates
  end
end
