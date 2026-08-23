# frozen_string_literal: true

# Serves the single HTML shell for every public address, and — importantly —
# computes the title, description and canonical URL on the server. The page
# content itself is rendered by React today, but a crawler that never runs the
# JavaScript still gets something true about the page it asked for, and an
# address that resolves to nothing returns a real 404 instead of an empty shell.
class PagesController < ApplicationController
  # These pages are still rendered by React; they get the SPA shell, not the
  # server-rendered public layout.
  layout 'application'

  before_action :redirect_to_canonical_city_path


  def home
    @page = page_metadata
  end

  private

  # The plain GET search form can only submit query parameters. A city belongs
  # in the path, so send the browser to the address we actually index.
  def redirect_to_canonical_city_path
    city_slug = request.query_parameters[:city_slug]
    return if city_slug.blank?

    target =
      case request.path
      when '/dentists' then city_dentists_path(city_slug:)
      when '/clinics' then city_clinics_path(city_slug:)
      when '/procedures' then city_procedures_path(city_slug:)
      end
    return if target.nil?

    redirect_to "#{target}#{query_string_without_city}", status: :moved_permanently
  end

  def query_string_without_city
    rest = request.query_parameters.except('city_slug').compact_blank
    rest.any? ? "?#{rest.to_query}" : ''
  end

  def page_metadata
    PageMetadata.build(
      heading: page_heading,
      description: page_description,
      canonical: canonical_url,
      noindex: private_page?
    )
  end

  def private_page?
    request.path.start_with?('/account', '/admin')
  end

  # rubocop:disable Metrics/MethodLength
  def page_heading
    case request.path
    when '/dentists' then 'Стоматологи'
    when '/clinics' then 'Стоматологические клиники'
    when '/procedures' then 'Стоматологические процедуры и цены'
    when '/account' then 'Личный кабинет'
    else contextual_heading
    end
  end

  def contextual_heading
    if params[:specialization_slug].present?
      "#{specialization.name} в городе #{city_name}"
    elsif params[:service_slug].present?
      "#{service.name} в городе #{city_name} — цены и врачи"
    elsif params[:city_slug].present?
      city_heading
    elsif params[:id].present?
      profile_heading
    end
  end
  # rubocop:enable Metrics/MethodLength

  def city_heading
    if request.path.start_with?('/clinics')
      "Стоматологические клиники в городе #{city_name}"
    elsif request.path.start_with?('/procedures')
      "Стоматологические процедуры в городе #{city_name} — цены"
    else
      "Стоматологи в городе #{city_name}"
    end
  end

  def profile_heading
    if request.path.start_with?('/dentist/')
      dentist = DentistProfile.approved.includes(:user, :specializations, :clinics).find(params[:id])
      [dentist.user.full_name, dentist.specializations.map(&:name).first].compact.join(', ')
    else
      clinic = Clinic.approved.find(params[:id])
      "#{clinic.name} — стоматология в городе #{clinic.city}"
    end
  end

  def page_description
    return 'Личный раздел.' if private_page?

    if params[:service_slug].present?
      "Где сделать #{service.name.downcase} в городе #{city_name}: клиники, цены и врачи."
    elsif params[:specialization_slug].present?
      "#{specialization.name} в городе #{city_name}: профили врачей, клиники, стоимость приёма и запись."
    elsif params[:city_slug].present?
      "Стоматологи и клиники в городе #{city_name}: профили, услуги и запись на приём."
    else
      'Найдите стоматолога или клинику, сравните услуги и цены и отправьте заявку на приём.'
    end
  end

  # Unknown slugs must 404. A page that renders fine for a city that does not
  # exist is a soft 404, which is worse than an error: it gets indexed.
  def city_name
    @city_name ||= Clinic.cities_by_slug.fetch(params[:city_slug]) { raise ActiveRecord::RecordNotFound }
  end

  def specialization
    @specialization ||= Specialization.by_slug(params[:specialization_slug]).sole
  rescue ActiveRecord::RecordNotFound
    raise ActiveRecord::RecordNotFound, "no specialization #{params[:specialization_slug]}"
  end

  def service
    @service ||= Service.by_slug(params[:service_slug]).sole
  rescue ActiveRecord::RecordNotFound
    raise ActiveRecord::RecordNotFound, "no service #{params[:service_slug]}"
  end
end
