# frozen_string_literal: true

# A plain GET form can only submit query parameters, but a city belongs in the
# path: that is the address we index and that people share. Whoever arrives with
# ?city_slug= gets sent to it once, so one page never has two URLs.
module CanonicalCityPath
  extend ActiveSupport::Concern

  PATHS = {
    '/dentists' => :city_dentists_path,
    '/clinics' => :city_clinics_path,
    '/procedures' => :city_procedures_path
  }.freeze

  included do
    before_action :redirect_to_canonical_city_path
  end

  private

  def redirect_to_canonical_city_path
    city_slug = request.query_parameters[:city_slug]
    return if city_slug.blank?

    helper = PATHS[request.path]
    return if helper.nil?

    redirect_to "#{send(helper, city_slug:)}#{query_string_without_city}", status: :moved_permanently
  end

  def query_string_without_city
    rest = request.query_parameters.except('city_slug').compact_blank
    rest.any? ? "?#{rest.to_query}" : ''
  end
end
