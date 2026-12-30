# frozen_string_literal: true

# Schema.org descriptions of what a page is about. This is how the rating we
# already compute turns into stars in a search result, and how a profile is read
# as a dentist with an address and a price rather than as a wall of text.
#
# `to_json` escapes HTML entities by default in Rails, so user-written text
# cannot close the script tag it sits in.
module StructuredDataHelper
  # The schema.org specialty every dentist and clinic here practises.
  DENTISTRY = 'https://schema.org/Dentistry'

  def json_ld(data)
    tag.script(raw(data.compact.to_json), type: 'application/ld+json') # rubocop:disable Rails/OutputSafety
  end

  # A dentist's practice, read the way Google reads a local medical business:
  # Dentist and Physician are both MedicalBusiness types, so the profile can
  # carry an address, a price and stars. The rating appears only once there
  # are real reviews behind it.
  def dentist_structured_data(dentist, clinics:, reviews:)
    {
      '@context' => 'https://schema.org',
      '@type' => %w[Dentist Physician],
      '@id' => "#{dentist_url(id: dentist)}#dentist",
      name: dentist.user.full_name,
      url: dentist_url(id: dentist),
      image: dentist_share_image_url(dentist),
      description: dentist.bio.presence,
      medicalSpecialty: DENTISTRY,
      knowsAbout: dentist.specializations.map(&:title).presence,
      address: clinics.map { |clinic| postal_address(clinic) }.presence,
      geo: geo_coordinates(clinics.find(&:located?)),
      telephone: clinics.first&.phone,
      priceRange: dentist.consultation_price_from ? t('dentists.card.price_from', price: money(dentist.consultation_price_from)) : nil,
      aggregateRating: aggregate_rating(dentist),
      review: reviews.map { |review| review_structured_data(review) }.presence
    }
  end

  def clinic_structured_data(clinic, reviews:)
    {
      '@context' => 'https://schema.org',
      '@type' => %w[Dentist MedicalClinic],
      '@id' => "#{clinic_url(id: clinic)}#clinic",
      name: clinic.name,
      url: clinic_url(id: clinic),
      image: clinic_share_image_url(clinic),
      description: clinic.description.presence,
      medicalSpecialty: DENTISTRY,
      address: postal_address(clinic),
      geo: geo_coordinates(clinic),
      telephone: clinic.phone,
      email: clinic.email,
      priceRange: clinic_price_range(clinic),
      openingHoursSpecification: opening_hours_specification(clinic).presence,
      aggregateRating: aggregate_rating(clinic),
      review: reviews.map { |review| review_structured_data(review) }.presence
    }
  end

  private

  def geo_coordinates(clinic)
    return nil unless clinic&.located?

    { '@type' => 'GeoCoordinates', latitude: clinic.latitude.to_f, longitude: clinic.longitude.to_f }
  end

  def clinic_price_range(clinic)
    from = clinic.clinic_services.filter_map(&:price_from).min
    t('dentists.card.price_from', price: money(from)) if from
  end

  def postal_address(clinic)
    {
      '@type' => 'PostalAddress',
      addressLocality: clinic.city,
      addressRegion: clinic.district.presence,
      streetAddress: clinic.address,
      addressCountry: 'KZ'
    }.compact
  end

  def aggregate_rating(subject)
    return nil if subject.reviews_count.to_i.zero?

    {
      '@type' => 'AggregateRating',
      ratingValue: subject.rating_average.to_f,
      reviewCount: subject.reviews_count,
      bestRating: Review::RATING_RANGE.max,
      worstRating: Review::RATING_RANGE.min
    }
  end

  def review_structured_data(review)
    {
      '@type' => 'Review',
      author: { '@type' => 'Person', name: review.author.first_name },
      datePublished: review.created_at.to_date.iso8601,
      reviewBody: review.body.presence,
      reviewRating: {
        '@type' => 'Rating',
        ratingValue: review.rating,
        bestRating: Review::RATING_RANGE.max,
        worstRating: Review::RATING_RANGE.min
      }
    }.compact
  end

  def opening_hours_specification(clinic)
    days = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday]

    clinic.opening_hours.in_order.map do |hour|
      {
        '@type' => 'OpeningHoursSpecification',
        dayOfWeek: "https://schema.org/#{days.fetch(hour.weekday)}",
        opens: hour.opens_at.strftime('%H:%M'),
        closes: hour.closes_at.strftime('%H:%M')
      }
    end
  end
end
