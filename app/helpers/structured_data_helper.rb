# frozen_string_literal: true

# Schema.org descriptions of what a page is about. This is how the rating we
# already compute turns into stars in a search result, and how a profile is read
# as a dentist with an address and a price rather than as a wall of text.
#
# `to_json` escapes HTML entities by default in Rails, so user-written text
# cannot close the script tag it sits in.
module StructuredDataHelper
  def json_ld(data)
    tag.script(raw(data.compact.to_json), type: 'application/ld+json') # rubocop:disable Rails/OutputSafety
  end

  def dentist_structured_data(dentist, clinics:, reviews:)
    {
      '@context' => 'https://schema.org',
      '@type' => 'Dentist',
      name: dentist.user.full_name,
      url: dentist_url(id: dentist),
      description: dentist.bio.presence,
      medicalSpecialty: dentist.specializations.map(&:name).presence,
      address: clinics.map { |clinic| postal_address(clinic) }.presence,
      telephone: clinics.first&.phone,
      priceRange: dentist.consultation_price_from ? "от #{dentist.consultation_price_from} KZT" : nil,
      aggregateRating: aggregate_rating(dentist),
      review: reviews.map { |review| review_structured_data(review) }.presence
    }
  end

  def clinic_structured_data(clinic, reviews:)
    {
      '@context' => 'https://schema.org',
      '@type' => 'Dentist',
      name: clinic.name,
      url: clinic_url(id: clinic),
      description: clinic.description.presence,
      address: postal_address(clinic),
      telephone: clinic.phone,
      email: clinic.email,
      openingHoursSpecification: opening_hours_specification(clinic).presence,
      aggregateRating: aggregate_rating(clinic),
      review: reviews.map { |review| review_structured_data(review) }.presence
    }
  end

  # Where this page sits, so a search result can show the path instead of a bare
  # URL.
  # The procedure guide's questions, so a search engine can show them as such.
  def faq_structured_data(items)
    {
      '@context' => 'https://schema.org',
      '@type' => 'FAQPage',
      mainEntity: items.map do |item|
        { '@type' => 'Question', name: item.question, acceptedAnswer: { '@type' => 'Answer', text: item.answer } }
      end
    }
  end

  def breadcrumbs_structured_data(items)
    {
      '@context' => 'https://schema.org',
      '@type' => 'BreadcrumbList',
      itemListElement: items.each_with_index.map do |(name, url), index|
        { '@type' => 'ListItem', position: index + 1, name:, item: url }
      end
    }
  end

  private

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
