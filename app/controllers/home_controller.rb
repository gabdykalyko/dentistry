# frozen_string_literal: true

# The front page: rendered by Rails so the search entry point and the popular
# specialities and procedures exist in the HTML.
class HomeController < ApplicationController
  POPULAR_LIMIT = 8
  # The procedures the front page names; the rest are one link away.
  POPULAR_SERVICES = %w[konsultaciya-i-osmotr lechenie-kariesa lechenie-pulpita professionalnaya-chistka-zubov
                        udalenie-zuba ustanovka-implanta koronka-na-zub brekety otbelivanie-zubov].freeze
  # Dentists shown with their free times on the first screen.
  FREE_NOW = 3
  # A city's average rating is shown once this many reviews stand behind it;
  # an average of two opinions is not a fact about the city's dentists.
  RATING_AFTER_REVIEWS = 5

  # Patients think in problems, not in specialities: nobody searches for an
  # endodontist. Each problem leads to a procedure page when the catalogue has
  # that procedure, otherwise to the dentists of the speciality that treats it.
  # One whose target does not exist is left out rather than linked to nothing.
  PROBLEMS = [
    { key: 'toothache', service: 'konsultaciya-i-osmotr', specialization: 'terapevt' },
    { key: 'extraction', service: 'udalenie-zuba', specialization: 'hirurg' },
    { key: 'implant', service: 'ustanovka-implanta', specialization: 'implantolog' },
    { key: 'bite', service: 'brekety', specialization: 'ortodont' },
    { key: 'gums', service: 'lechenie-desen', specialization: 'parodontolog' },
    { key: 'cleaning', service: 'professionalnaya-chistka-zubov', specialization: 'parodontolog' },
    { key: 'child', service: 'lechenie-kariesa-molochnogo-zuba', specialization: 'detskiy-stomatolog' },
    { key: 'crown', service: 'koronka-na-zub', specialization: 'ortoped' }
  ].freeze

  def show
    @problems = problem_links
    @specializations = Specialization.order(:name).limit(POPULAR_LIMIT)
    @services = Service.where(slug: POPULAR_SERVICES).sort_by { |service| POPULAR_SERVICES.index(service.slug) }
    @services_count = Service.count
    @free_day, @free_cards = free_now
    @stats = city_stats
    @hero_faces = hero_faces
    @hero_case = hero_case

    @page = PageMetadata.build(
      heading: t('seo.home.title', city: current_city_name),
      description: t('seo.home.description', city: current_city_name),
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

  # The numbers under the search, counted, never typed in: on an empty
  # catalogue (the beta) each one that is zero simply is not there.
  def city_stats
    dentists = DentistProfile.approved.in_city_slug(current_city_slug)
    ids = dentists.select(:id)
    rated = DentistProfile.where(id: ids).where('reviews_count > 0')
    reviews = rated.sum(:reviews_count)
    rating = (rated.sum(Arel.sql('rating_average * reviews_count')) / reviews).round(1) if reviews >= RATING_AFTER_REVIEWS

    { dentists: dentists.count, cases: DentistCase.approved.where(dentist_profile_id: ids).count, rating: }
  end

  # Real faces for the first screen: dentists in this city who added a photo.
  def hero_faces
    DentistProfile.approved.in_city_slug(current_city_slug).joins(:photo_attachment)
                  .includes(:user, photo_attachment: :blob).order(rating_average: :desc, updated_at: :desc)
                  .limit(2).to_a
  end

  # The newest published case in this city that has a before and an after of
  # the same view: the product's second promise, on the first screen.
  def hero_case
    DentistCase.approved.where(dentist_profile_id: DentistProfile.approved.in_city_slug(current_city_slug).select(:id))
               .includes(dentist_profile: :user, photos: { image_attachment: :blob })
               .order(created_at: :desc).limit(10)
               .find { |dentist_case| dentist_case.photo_layout.comparisons.any? }
  end

  # Only what somebody in the city being browsed actually does: a button that
  # leads to "0 врачей" is worse than no button.
  def problem_links
    doctors = DentistProfile.approved.in_city_slug(current_city_slug)
    specializations = doctors.joins(:specializations).distinct.pluck('specializations.slug').to_set
    services = procedures_done_by(doctors)

    PROBLEMS.filter_map do |problem|
      path = problem_path(problem, services:, specializations:)
      [problem[:key], path] if path
    end
  end

  def procedures_done_by(doctors)
    offered = DentistProfile.offers(Service.all).where(dentist_profile_id: doctors.select(:id))
    Service.where(slug: PROBLEMS.pluck(:service).compact, id: offered.select('clinic_services.service_id'))
           .pluck(:slug).to_set
  end

  def problem_path(problem, services:, specializations:)
    city_slug = current_city_slug
    return city_service_procedures_path(city_slug:, service_slug: problem[:service]) if services.include?(problem[:service])
    return unless specializations.include?(problem[:specialization])

    city_specialization_dentists_path(city_slug:, specialization_slug: problem[:specialization])
  end
end
