# frozen_string_literal: true

# The sitemap lists only addresses that actually have something on them: a
# landing page for a city and specialization with no dentists behind it is thin
# content, and asking a crawler to index it costs more than it returns.
#
# Every address is listed once per language, each entry naming the other as its
# hreflang alternate. Both exist only while SEO_INDEXING=on
# (config.x.indexing): a closed deployment has no sitemap and a robots.txt that
# turns every crawler away.
class SitemapsController < ApplicationController
  # Signed-in and machine surfaces, in both languages. Each page there also
  # says noindex; this saves the crawl.
  PRIVATE_PATHS = %w[/account /app /visits /appointments /slots /suggest /cases/*/report /city /admin /graphql
                     /graphiql /telegram /api /events /users].freeze

  def show
    return head(:not_found) unless Rails.configuration.x.indexing

    @urls = static_urls + city_urls + specialization_urls + service_urls + profile_urls + journal_urls

    render formats: [:xml]
  end

  def robots
    return render(plain: "User-agent: *\nDisallow: /\n") unless Rails.configuration.x.indexing

    render plain: open_robots
  end

  private

  def open_robots
    disallowed = PRIVATE_PATHS.flat_map do |path|
      localized = %w[/app /admin /graphql /graphiql /telegram /api /events /users].include?(path) ? [] : ["/kk#{path}"]
      [path, *localized]
    end

    lines = ['User-agent: *', 'Allow: /', *disallowed.map { |path| "Disallow: #{path}" }, '',
             "Sitemap: #{sitemap_url(host: request.host_with_port, protocol: request.protocol)}"]
    "#{lines.join("\n")}\n"
  end

  # Builds one entry per language from a route name and its arguments:
  # Russian at the bare path, Kazakh under /kk.
  def entry(route, priority:, lastmod: nil, locales: PUBLIC_LOCALES, **args)
    alternates = locales.index_with do |locale|
      public_send(:"#{route}_url", **args, locale: locale == I18n.default_locale ? nil : locale)
    end

    alternates.values.map { |loc| { loc:, alternates: alternates.size > 1 ? alternates : {}, lastmod:, priority: } }
  end

  def static_urls
    # /dentists, /clinics and /procedures redirect to a city: only the city
    # addresses are listed.
    entry(:root, priority: '1.0')
  end

  # Facts have no page of their own; articles and notes do. A post is written
  # in one language, so it is listed once, at the address in that language.
  def journal_urls
    entry(:journal, priority: '0.6') +
      Post.live.where.not(kind: :fact).pluck(:slug, :locale, :updated_at).flat_map do |slug, locale, updated_at|
        entry(:journal_post, slug:, locales: [locale.to_sym], lastmod: updated_at.to_date.iso8601, priority: '0.6')
      end
  end

  def city_slugs
    @city_slugs ||= Clinic.approved.distinct.pluck(:city_slug)
  end

  def city_urls
    city_slugs.flat_map do |city_slug|
      entry(:city_dentists, city_slug:, priority: '0.9') +
        entry(:city_clinics, city_slug:, priority: '0.7') +
        entry(:city_procedures, city_slug:, priority: '0.7')
    end
  end

  # City and specialization pairs that have at least one approved dentist.
  def specialization_urls
    DentistProfile.approved
                  .joins(:clinics, :specializations)
                  .distinct
                  .pluck('clinics.city_slug', 'specializations.slug')
                  .flat_map do |city_slug, specialization_slug|
      entry(:city_specialization_dentists, city_slug:, specialization_slug:, priority: '0.8')
    end
  end

  # City and procedure pairs with a clinic that has a price and a dentist who
  # does it.
  # X-rays and CT need no dentist: their pages list clinics.
  def service_urls
    with_dentists = ClinicService.joins(:service, clinic: { clinic_memberships: { dentist_profile: :dentist_services } })
                                 .merge(Clinic.approved).merge(ClinicMembership.active).merge(DentistProfile.approved)
                                 .where('dentist_services.service_id = clinic_services.service_id')
    by_clinic = ClinicService.joins(:service, :clinic).merge(Clinic.approved)
                             .where(services: { category: 'Диагностика' }).where.not(services: { slug: Service::CONSULTATION })
    (service_pairs(with_dentists) | service_pairs(by_clinic)).flat_map do |city_slug, service_slug|
      entry(:city_service_procedures, city_slug:, service_slug:, priority: '0.8')
    end
  end

  def service_pairs(scope) = scope.distinct.pluck('clinics.city_slug', 'services.slug')

  def profile_urls
    DentistProfile.approved.pluck(:id, :updated_at).flat_map do |id, updated_at|
      entry(:dentist, id:, lastmod: updated_at.to_date.iso8601, priority: '0.7')
    end +
      Clinic.approved.pluck(:id, :updated_at).flat_map do |id, updated_at|
        entry(:clinic, id:, lastmod: updated_at.to_date.iso8601, priority: '0.6')
      end
  end
end
