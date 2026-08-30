# frozen_string_literal: true

# The front page: rendered by Rails so the search entry point and the popular
# specialities and procedures exist in the HTML.
class HomeController < ApplicationController
  POPULAR_LIMIT = 8

  def show
    @specializations = Specialization.order(:name).limit(POPULAR_LIMIT)
    @services = Service.order(:name).limit(POPULAR_LIMIT).select(&:slug)
    @services_count = Service.count

    @page = PageMetadata.build(
      heading: t('home.meta.heading', city: current_city_name || t('home.meta.country')),
      description: t('home.meta.description'),
      canonical: canonical_url
    )
  end
end
