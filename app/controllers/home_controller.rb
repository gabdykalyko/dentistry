# frozen_string_literal: true

# The front page: rendered by Rails so the search entry point, the city list and
# the popular specialities and procedures exist in the HTML.
class HomeController < ApplicationController
  POPULAR_LIMIT = 6

  def show
    @cities = Clinic.cities_by_slug.sort_by(&:last)
    @specializations = Specialization.order(:name).limit(POPULAR_LIMIT)
    @services = Service.order(:name).limit(POPULAR_LIMIT)
    @specializations_count = Specialization.count
    @services_count = Service.count

    @page = PageMetadata.build(
      heading: 'Стоматологи и клиники Казахстана',
      description: 'Найдите стоматолога или клинику, сравните услуги и цены и отправьте заявку на приём.',
      canonical: canonical_url
    )
  end
end
