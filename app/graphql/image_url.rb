# frozen_string_literal: true

# Absolute URLs for the app's pictures: the app has no page to resolve a
# relative one against, so the request's own host goes in (context[:base_url]).
# Sizes match the site's (PortraitsHelper::PORTRAIT_SIZES).
module ImageUrl
  QUALITY = { strip: true, quality: 82 }.freeze

  module_function

  # A dentist's square portrait, or nil until they add one.
  def portrait(dentist, size, base_url)
    return unless dentist.photo.attached?

    edge = PortraitsHelper::PORTRAIT_SIZES.fetch(size)
    url(dentist.photo.variant(resize_to_fill: [edge, edge], saver: QUALITY), base_url)
  end

  def url(variant, base_url)
    Rails.application.routes.url_helpers.rails_representation_url(variant, host: base_url)
  end
end
