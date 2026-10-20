# frozen_string_literal: true

# The front page: rendered by Rails so the search entry point and the popular
# specialities and procedures exist in the HTML.
class HomeController < ApplicationController
  POPULAR_LIMIT = 8
  # Dentists shown with their free times on the first screen.
  FREE_NOW = 3

  # Patients think in problems, not in specialities: nobody searches for an
  # endodontist. Each problem leads to a procedure page when the catalogue has
  # that procedure, otherwise to the dentists of the speciality that treats it.
  # One whose target does not exist is left out rather than linked to nothing.
  PROBLEMS = [
    { key: 'toothache', specialization: 'terapevt' },
    { key: 'extraction', specialization: 'hirurg' },
    { key: 'implant', service: 'ustanovka-implanta', specialization: 'implantolog' },
    { key: 'bite', specialization: 'ortodont' },
    { key: 'gums', specialization: 'parodontolog' },
    { key: 'cleaning', service: 'professionalnaya-chistka-zubov', specialization: 'parodontolog' },
    { key: 'child', specialization: 'detskiy-stomatolog' },
    { key: 'crown', specialization: 'ortoped' }
  ].freeze

  def show
    @problems = problem_links
    @specializations = Specialization.order(:name).limit(POPULAR_LIMIT)
    @services = Service.order(:name).limit(POPULAR_LIMIT).select(&:slug)
    @services_count = Service.count
    @free_day, @free_cards = free_now

    @page = PageMetadata.build(
      heading: t('home.meta.heading', city: current_city_name || t('home.meta.country')),
      description: t('home.meta.description'),
      canonical: canonical_url
    )
  end

  private

  # A few dentists with free time today, or tomorrow when today is full or
  # over: the first screen should show that booking here works now, with times
  # that book in two clicks. The same Listing as the dentist list, so the
  # cards cannot disagree with it.
  def free_now
    [Date.current, Date.current + 1].each do |day|
      cards = Dentists::Services::Listing.new(city_slug: current_city_slug, date: day).cards
                                         .select { |card| card.membership && card.slots.first&.first == day }
                                         .first(FREE_NOW)
      return [day, cards] if cards.any?
    end
    [nil, []]
  end

  def problem_links
    services = Service.where(slug: PROBLEMS.filter_map { |problem| problem[:service] }).pluck(:slug).to_set
    specializations = Specialization.where(slug: PROBLEMS.filter_map { |problem| problem[:specialization] })
                                    .pluck(:slug).to_set
    city_slug = current_city_slug

    PROBLEMS.filter_map do |problem|
      path = if services.include?(problem[:service])
               city_service_procedures_path(city_slug:, service_slug: problem[:service])
             elsif specializations.include?(problem[:specialization])
               city_specialization_dentists_path(city_slug:, specialization_slug: problem[:specialization])
             end
      [problem[:key], path] if path
    end
  end
end
