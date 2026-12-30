# frozen_string_literal: true

# Titles and descriptions for the dentist list and a dentist's profile, written
# for what a patient in Almaty types: the speciality, the city, how many
# doctors, the rating and the price. Reads the controller's @specialization,
# @total_count, @dentist and @clinics.
module DentistPageMetadata
  extend ActiveSupport::Concern

  private

  # "Ортодонт в Алматы — 12 врачей, цены и отзывы": the speciality, the city
  # and how many doctors stand behind the page. An empty list keeps the plain
  # heading rather than promising "0 врачей".
  def index_heading
    city = current_city_name
    specialization = @specialization&.title
    if @total_count.positive?
      dentists = t('seo.dentists_count', count: @total_count)
      return t('seo.dentists.title_specialization', specialization:, city:, dentists:) if specialization

      return t('seo.dentists.title', city:, dentists:)
    end
    return t('dentists.index.heading_specialization', specialization:, city:) if specialization

    t('dentists.index.heading', city:)
  end

  def index_description
    city = current_city_name
    specialization = @specialization&.title
    if @total_count.positive?
      dentists = t('seo.dentists_count', count: @total_count)
      return t('seo.dentists.description_specialization', specialization:, city:, dentists:) if specialization

      return t('seo.dentists.description', city:, dentists:)
    end
    return t('dentists.index.meta_specialization', specialization:, city:) if specialization

    t('dentists.index.meta', city:)
  end

  # "Алия Серик — ортодонт в Алматы: отзывы, цены, запись".
  def show_heading
    name = @dentist.user.full_name
    city = @clinics.first&.city || current_city_name
    specialization = @dentist.specializations.first&.title
    return t('seo.dentist.title_plain', name:, city:) unless specialization

    t('seo.dentist.title', name:, city:, specialization: specialization.downcase)
  end

  def show_description
    parts = [@dentist.user.full_name]
    parts << @dentist.specializations.map(&:title).join(', ') if @dentist.specializations.any?
    parts << t('dentists.show.experience_years', count: @dentist.years_of_experience) if @dentist.years_of_experience
    parts.push(*trust_parts)
    parts << @clinics.map(&:name).join(', ') if @clinics.any?

    t('seo.dentist.description', summary: parts.join(' · '))
  end

  # The rating once there are reviews, and the price of a visit once a clinic
  # has named one.
  def trust_parts
    parts = []
    if @dentist.reviews_count.to_i.positive?
      parts << t('seo.dentist.rating', rating: @dentist.rating_average.to_f.round(1),
                                       reviews: t('seo.reviews_count', count: @dentist.reviews_count))
    end
    price = @dentist.consultation_price_from
    parts << t('seo.dentist.price', price: helpers.money(price)) if price
    parts
  end
end
