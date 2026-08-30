# frozen_string_literal: true

# Choosing a city. It is a decision about the whole visit, not a filter on one
# listing, so it is made in the header, remembered, and never asked again.
class CitiesController < ApplicationController
  # Where to land after switching. Staying on the same kind of listing is what
  # someone changing city almost always means; from anywhere else, the front
  # page of the new city.
  TARGETS = {
    'dentists' => :city_dentists_path,
    'clinics' => :city_clinics_path,
    'procedures' => :city_procedures_path
  }.freeze

  def update
    slug = params[:city_slug].to_s
    return redirect_to(root_path) unless available_cities.key?(slug)

    cookies[CanonicalCityPath::COOKIE] = { value: slug, expires: CanonicalCityPath::COOKIE_TTL.from_now }

    helper = TARGETS[params[:from].to_s]
    redirect_to helper ? send(helper, city_slug: slug) : root_path
  end
end
