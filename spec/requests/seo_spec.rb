# frozen_string_literal: true

require 'rails_helper'

# The pages are rendered by React, so a crawler that does not run JavaScript
# sees only what Rails puts in the document head. These specs pin that, and pin
# that an address which resolves to nothing returns 404 rather than an empty
# shell — a soft 404 is worse than an error, because it gets indexed.
RSpec.describe 'SEO surface', type: :request do
  let!(:clinic) { create_approved_clinic(name: 'Smile City', city: 'Алматы') }
  let!(:specialization) { Specialization.create!(name: 'Ортодонт') }
  let!(:service) { Service.create!(name: 'Установка импланта', category: 'Имплантология') }

  def title
    response.body[%r{<title>(.*?)</title>}, 1]
  end

  it 'slugifies Russian and Kazakh names for URLs' do
    expect(Slug.call('Алматы')).to eq('almaty')
    expect(Slug.call('Установка импланта')).to eq('ustanovka-implanta')
    expect(Slug.call('Қарағанды')).to eq('qaragandy')
    expect(specialization.slug).to eq('ortodont')
    expect(clinic.city_slug).to eq('almaty')
  end

  it 'names the city on a city landing page' do
    get '/dentists/almaty'

    expect(response).to have_http_status(:ok)
    expect(title).to include('Стоматологи в Алматы')
  end

  it 'names both the specialization and the city on a specialization landing page' do
    get '/dentists/almaty/ortodont'

    expect(title).to include('Ортодонт', 'Алматы')
  end

  it 'names the procedure and the city on a procedure landing page' do
    get '/procedures/almaty/ustanovka-implanta'

    expect(title).to include('Установка импланта', 'Алматы')
  end

  it 'returns 404 for a city that does not exist' do
    get '/dentists/atlantida'

    expect(response).to have_http_status(:not_found)
  end

  it 'returns 404 for a specialization that does not exist' do
    get '/dentists/almaty/kosmonavt'

    expect(response).to have_http_status(:not_found)
  end

  it 'keeps query parameters out of the canonical URL' do
    get '/dentists/almaty?query=implant&utm_source=x'

    expect(response.body).to include('rel="canonical" href="http://www.example.com/dentists/almaty"')
  end

  it 'keeps private pages out of the index' do
    get '/account'

    expect(response.body).to include('name="robots" content="noindex, nofollow"')
  end

  it 'points robots.txt at the sitemap and away from private paths' do
    get '/robots.txt'

    expect(response.body).to include('Disallow: /account', 'Disallow: /admin', '/sitemap.xml')
  end

  it 'keeps a whole NOINDEX deployment (the beta) out of search engines' do
    allow(Rails.configuration.x).to receive(:noindex).and_return(true)

    get '/robots.txt'
    expect(response.body).to eq("User-agent: *\nDisallow: /\n")

    get '/dentists/almaty'
    expect(response.body).to include('name="robots" content="noindex, nofollow"')
  end

  describe 'sitemap' do
    it 'lists city landing pages' do
      get '/sitemap.xml'

      expect(response.body).to include('/dentists/almaty', '/clinics/almaty', '/procedures/almaty')
    end

    it 'lists a specialization landing page only when a dentist backs it' do
      get '/sitemap.xml'
      expect(response.body).not_to include('/dentists/almaty/ortodont')

      create_dentist_with(specialization:, clinic:)
      get '/sitemap.xml'
      expect(response.body).to include('/dentists/almaty/ortodont')
    end

    it 'lists a procedure landing page only when a clinic offers it' do
      get '/sitemap.xml'
      expect(response.body).not_to include('/procedures/almaty/ustanovka-implanta')

      ClinicService.create!(clinic:, service:, price_from: 100_000)
      get '/sitemap.xml'
      expect(response.body).to include('/procedures/almaty/ustanovka-implanta')
    end
  end

  def create_approved_clinic(name:, city:)
    Clinic.create!(
      name:, city:, description: 'Friendly clinic', address: 'ул. Абая 10',
      phone: '+77030000010', email: 'clinic@example.com', status: :approved
    )
  end

  def create_dentist_with(specialization:, clinic:)
    user = User.create!(
      phone: '+77030000012', email: 'seo-dentist@example.com', first_name: 'Aruzhan', last_name: 'Saparova',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 5, specializations: [specialization])
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end
end
