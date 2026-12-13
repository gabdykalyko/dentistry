# frozen_string_literal: true

# The sitemap lists only addresses that actually have something on them: a
# landing page for a city and specialization with no dentists behind it is thin
# content, and asking a crawler to index it costs more than it returns.
class SitemapsController < ApplicationController
  def show
    @urls = static_urls + city_urls + specialization_urls + service_urls + profile_urls + journal_urls

    render formats: [:xml]
  end

  def robots
    return render(plain: "User-agent: *\nDisallow: /\n") if Rails.configuration.x.noindex

    render plain: <<~ROBOTS
      User-agent: *
      Allow: /
      Disallow: /account
      Disallow: /admin
      Disallow: /graphql

      Sitemap: #{sitemap_url(host: request.host_with_port, protocol: request.protocol)}
    ROBOTS
  end

  private

  def static_urls
    [
      { loc: root_url, priority: '1.0' },
      { loc: dentists_url, priority: '0.9' },
      { loc: clinics_url, priority: '0.8' },
      { loc: procedures_url, priority: '0.8' }
    ]
  end

  # Facts have no page of their own; articles and notes do.
  def journal_urls
    [{ loc: journal_url, priority: '0.6' }] +
      Post.live.where.not(kind: :fact).pluck(:slug, :updated_at).map do |slug, updated_at|
        { loc: journal_post_url(slug:), lastmod: updated_at.to_date.iso8601, priority: '0.6' }
      end
  end

  def city_slugs
    @city_slugs ||= Clinic.approved.distinct.pluck(:city_slug)
  end

  def city_urls
    city_slugs.flat_map do |city_slug|
      [
        { loc: city_dentists_url(city_slug:), priority: '0.9' },
        { loc: city_clinics_url(city_slug:), priority: '0.7' },
        { loc: city_procedures_url(city_slug:), priority: '0.7' }
      ]
    end
  end

  # City and specialization pairs that have at least one approved dentist.
  def specialization_urls
    DentistProfile.approved
                  .joins(:clinics, :specializations)
                  .distinct
                  .pluck('clinics.city_slug', 'specializations.slug')
                  .map do |city_slug, specialization_slug|
      { loc: city_specialization_dentists_url(city_slug:, specialization_slug:), priority: '0.8' }
    end
  end

  # City and procedure pairs that some clinic in that city actually offers.
  def service_urls
    ClinicService.joins(:clinic, :service)
                 .merge(Clinic.approved)
                 .distinct
                 .pluck('clinics.city_slug', 'services.slug')
                 .map do |city_slug, service_slug|
      { loc: city_service_procedures_url(city_slug:, service_slug:), priority: '0.8' }
    end
  end

  def profile_urls
    DentistProfile.approved.pluck(:id).map { |id| { loc: dentist_url(id:), priority: '0.6' } } +
      Clinic.approved.pluck(:id).map { |id| { loc: clinic_url(id:), priority: '0.6' } }
  end
end
