# frozen_string_literal: true

# Faces and logos. A dentist's photo is stored as a 1000px square
# (Dentists::Services::DentistPhoto); pages ask for the size they show, at
# twice the CSS size for sharp screens.
module PortraitsHelper
  PORTRAIT_SIZES = { small: 160, medium: 400, large: 800 }.freeze

  def dentist_photo_url(dentist, size)
    return unless dentist.photo.attached?

    edge = PORTRAIT_SIZES.fetch(size)
    url_for(dentist.photo.variant(resize_to_fill: [edge, edge], saver: { strip: true, quality: 82 }))
  end

  # A clinic's logo or first photo, whichever exists, for a list or a header.
  def clinic_image_url(clinic, size, kind: :logo)
    image = kind == :logo ? clinic.logo : clinic.photos.first
    return unless image&.attached?

    edge = PORTRAIT_SIZES.fetch(size)
    transform = kind == :logo ? { resize_to_limit: [edge, edge] } : { resize_to_fill: [edge * 2, edge] }
    url_for(image.variant(**transform, saver: { strip: true, quality: 82 }))
  end

  # Absolute URLs for a share card (Open Graph, Twitter) and for JSON-LD, which
  # a crawler reads without the page's host to resolve a path against.
  def dentist_share_image_url(dentist)
    return unless dentist.photo.attached?

    edge = PORTRAIT_SIZES.fetch(:large)
    polymorphic_url(dentist.photo.variant(resize_to_fill: [edge, edge], saver: { strip: true, quality: 82 }))
  end

  def clinic_share_image_url(clinic)
    image = clinic.logo.attached? ? clinic.logo : clinic.photos.first
    # `photos.first` is an attachment (or nil), the logo a proxy that may be empty.
    return unless image && (!image.respond_to?(:attached?) || image.attached?)

    edge = PORTRAIT_SIZES.fetch(:large)
    polymorphic_url(image.variant(resize_to_limit: [edge, edge], saver: { strip: true, quality: 82 }))
  end

  # The site's own picture, for pages that have none of their own.
  def default_share_image_url
    "#{request.base_url}/og-image.png"
  end

  # "АС" for Алия Серик: what stands in for a face until there is one.
  def initials(name)
    name.to_s.split.first(2).filter_map { |part| part[0] }.join.upcase
  end
end
