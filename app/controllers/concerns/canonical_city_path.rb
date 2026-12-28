# frozen_string_literal: true

# The city is a decision a visitor makes once, not a filter they re-apply on
# every page. A listing therefore always lives at a city address: whoever asks
# for one without a city is sent to the city they are browsing, and the choice
# is remembered so the next visit starts there.
#
# The old `?city_slug=` form parameter still works and still resolves to the
# path, because links with it are out in the world.
module CanonicalCityPath
  extend ActiveSupport::Concern

  PATHS = {
    'dentists' => :city_dentists_path,
    'clinics' => :city_clinics_path,
    'procedures' => :city_procedures_path
  }.freeze

  COOKIE = :city
  # A year: long enough that a patient never re-picks, short enough that a
  # forgotten choice on a shared computer eventually lapses.
  COOKIE_TTL = 1.year

  included do
    before_action :reject_unknown_city
    before_action :remember_chosen_city
    before_action :redirect_to_city_path
  end

  private

  # An address naming a city nobody practises in must 404. Falling back to the
  # default city instead would answer /dentists/atlantis with Almaty's dentists
  # under a canonical URL that says Atlantis — an indexed soft 404, which is
  # worse than an error.
  def reject_unknown_city
    slug = params[:city_slug].presence
    return if slug.blank? || available_cities.key?(slug)
    # Nothing approved anywhere yet: the launch city still answers, so a fresh
    # install has a catalogue; any other name is as unknown as ever.
    return if available_cities.empty? && slug == ApplicationController::DEFAULT_CITY_SLUG

    raise ActiveRecord::RecordNotFound
  end

  def remember_chosen_city
    chosen = request.query_parameters[:city_slug].presence || params[:city_slug].presence
    return if chosen.blank?
    return unless available_cities.key?(chosen)

    cookies[COOKIE] = { value: chosen, expires: COOKIE_TTL.from_now }
  end

  def redirect_to_city_path
    # Listings only. A profile is one dentist or one clinic — it has a city, but
    # it is not a page *of* a city, and sending /dentist/:id to the catalogue is
    # how the whole profile surface disappeared the first time this ran.
    return unless action_name == 'index'

    helper = PATHS[controller_name]
    return if helper.nil?

    from_query = request.query_parameters[:city_slug].presence
    return redirect_to_city(helper, from_query, :moved_permanently) if from_query.present?
    return if params[:city_slug].present?

    # Temporary, not permanent: which city this lands on depends on who is
    # asking, so it must not be cached as if it were the one true answer.
    redirect_to_city(helper, current_city_slug, :found)
  end

  def redirect_to_city(helper, city_slug, status)
    return if city_slug.blank?

    redirect_to "#{send(helper, city_slug:)}#{query_string_without_city}", status: status
  end

  def query_string_without_city
    rest = request.query_parameters.except('city_slug').compact_blank
    rest.any? ? "?#{rest.to_query}" : ''
  end
end
