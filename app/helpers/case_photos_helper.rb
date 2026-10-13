# frozen_string_literal: true

# Case photos are stored at up to 2400px; pages ask for the size they show.
module CasePhotosHelper
  CASE_PHOTO_SIZES = { thumb: 320, medium: 800, large: 1600 }.freeze

  def case_photo_url(photo, size)
    edge = CASE_PHOTO_SIZES.fetch(size)

    url_for(photo.image.variant(resize_to_limit: [edge, edge], saver: { strip: true, quality: 82 }))
  end
end
