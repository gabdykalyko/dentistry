# frozen_string_literal: true

# Serves the single HTML shell for every public address, and — importantly —
# computes the title, description and canonical URL on the server. The page
# content itself is rendered by React today, but a crawler that never runs the
# JavaScript still gets something true about the page it asked for, and an
# address that resolves to nothing returns a real 404 instead of an empty shell.
class PagesController < ApplicationController
  SITE_NAME = 'Dentistry'

  def home
    @page = page_metadata
  end

  private

  def page_metadata
    PageMetadata.new(
      title: [page_heading, SITE_NAME].compact.join(' — '),
      description: page_description,
      canonical: request.original_url.split('?').first,
      noindex: private_page?
    )
  end

  PageMetadata = Struct.new(:title, :description, :canonical, :noindex, keyword_init: true)

  def private_page?
    request.path.start_with?('/account', '/admin')
  end

  # rubocop:disable Metrics/MethodLength
  def page_heading
    case request.path
    when '/' then 'Стоматологи и клиники Казахстана'
    when '/dentists' then 'Стоматологи'
    when '/clinics' then 'Стоматологические клиники'
    when '/procedures' then 'Стоматологические процедуры и цены'
    when '/account' then 'Личный кабинет'
    when '/admin/moderation' then 'Модерация'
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
