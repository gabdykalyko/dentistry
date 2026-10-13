# frozen_string_literal: true

# Case photos are stored at up to 2400px; pages ask for the size they show.
module CasePhotosHelper
  CASE_PHOTO_SIZES = { thumb: 320, medium: 800, large: 1600 }.freeze

  def case_photo_url(photo, size)
    edge = CASE_PHOTO_SIZES.fetch(size)

    url_for(photo.image.variant(resize_to_limit: [edge, edge], saver: { strip: true, quality: 82 }))
  end

  # The key a case's procedure page is looked up by: the catalogue slug, or the
  # slug of the free-text name older cases carry.
  def case_procedure_slug(dentist_case)
    dentist_case.service&.slug || Slug.call(dentist_case.procedure_name.to_s).presence
  end
end
