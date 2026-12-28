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
    CGI.unescapeHTML(response.body[%r{<title>(.*?)</title>}, 1])
  end

  def meta(name, attribute: 'name')
    CGI.unescapeHTML(response.body[/<meta #{attribute}="#{Regexp.escape(name)}" content="(.*?)">/, 1].to_s)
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
    get '/visits'

    expect(response.body).to include('name="robots" content="noindex, nofollow"')
  end

  describe 'the indexing switch (SEO_INDEXING)' do
    it 'is closed by default: robots.txt turns crawlers away, no sitemap, every page says noindex' do
      get '/robots.txt'
      expect(response.body).to eq("User-agent: *\nDisallow: /\n")

      get '/sitemap.xml'
      expect(response).to have_http_status(:not_found)

      get '/dentists/almaty'
      expect(response.body).to include('name="robots" content="noindex, nofollow"')
    end

    it 'opens robots.txt, the sitemap and the pages together', :indexing do
      get '/robots.txt'
      expect(response.body).to include("Allow: /\n", 'Sitemap: http://www.example.com/sitemap.xml')
      expect(response.body).not_to include("Disallow: /\n")

      get '/sitemap.xml'
      expect(response).to have_http_status(:ok)

      get '/dentists/almaty'
      expect(response.body).not_to include('name="robots"')
    end

    it 'keeps private pages out even when open', :indexing do
      get '/visits'
      expect(response.body).to include('name="robots" content="noindex, nofollow"')

      get '/robots.txt'
      expect(response.body).to include('Disallow: /account', 'Disallow: /kk/account', 'Disallow: /app', 'Disallow: /visits',
                                       'Disallow: /admin', 'Disallow: /graphql')
    end
  end

  describe 'sitemap', :indexing do
    it 'lists city landing pages in both languages, each naming the other' do
      get '/sitemap.xml'

      expect(response.body).to include('<loc>http://www.example.com/dentists/almaty</loc>',
                                       '<loc>http://www.example.com/kk/dentists/almaty</loc>',
                                       '/clinics/almaty', '/procedures/almaty')
      expect(response.body).to include(
        '<xhtml:link rel="alternate" hreflang="kk" href="http://www.example.com/kk/dentists/almaty"/>',
        '<xhtml:link rel="alternate" hreflang="x-default" href="http://www.example.com/dentists/almaty"/>'
      )
      expect(Nokogiri::XML(response.body).errors).to be_empty
    end

    it 'lists profiles' do
      dentist = create_dentist_with(specialization:, clinic:)
      get '/sitemap.xml'

      expect(response.body).to include("/dentist/#{dentist.id}", "/kk/dentist/#{dentist.id}", "/clinic/#{clinic.id}")
    end

    it 'lists a specialization landing page only when a dentist backs it' do
      get '/sitemap.xml'
      expect(response.body).not_to include('/dentists/almaty/ortodont')

      create_dentist_with(specialization:, clinic:)
      get '/sitemap.xml'
      expect(response.body).to include('/dentists/almaty/ortodont')
    end

    it 'lists a procedure landing page only when a clinic offers it and a dentist does it' do
      get '/sitemap.xml'
      expect(response.body).not_to include('/procedures/almaty/ustanovka-implanta')

      ClinicService.create!(clinic:, service:, price_from: 100_000)
      get '/sitemap.xml'
      expect(response.body).not_to include('/procedures/almaty/ustanovka-implanta')

      create_dentist_with(specialization:, clinic:)
      get '/sitemap.xml'
      expect(response.body).to include('/procedures/almaty/ustanovka-implanta', '/kk/procedures/almaty/ustanovka-implanta')
    end
  end

  describe 'titles and descriptions for Almaty searches' do
    it 'puts the price and the number of dentists into a procedure title' do
      create_dentist_with(specialization:, clinic:)
      ClinicService.create!(clinic:, service:, price_from: 150_000, price_to: 300_000)

      get '/procedures/almaty/ustanovka-implanta'

      expect(title).to eq('Установка импланта в Алматы — цены от 150 000 ₸, 1 врач — StomDoc')
      expect(meta('description')).to start_with('Установка импланта в Алматы: цены от 150 000 ₸ до 300 000 ₸ в 1 клинике.')
    end

    it 'writes the same page in Kazakh under /kk' do
      create_dentist_with(specialization:, clinic:)
      ClinicService.create!(clinic:, service:, price_from: 150_000)

      get '/kk/procedures/almaty/ustanovka-implanta'

      expect(title).to eq('Алматы қаласындағы Установка импланта — бағасы 150 000 ₸ бастап, 1 дәрігер — StomDoc')
      expect(response.body).to include('<meta property="og:locale" content="kk_KZ">')
    end

    it 'counts the dentists on a specialization page' do
      create_dentist_with(specialization:, clinic:)

      get '/dentists/almaty/ortodont'

      expect(title).to eq('Ортодонт в Алматы — 1 врач, цены и отзывы — StomDoc')
    end

    it 'names a dentist with the speciality and the city' do
      dentist = create_dentist_with(specialization:, clinic:)

      get "/dentist/#{dentist.id}"

      expect(title).to eq('Aruzhan Saparova — ортодонт в Алматы: отзывы, цены, запись — StomDoc')
      expect(response.body).to include('<meta property="og:type" content="profile">')
    end
  end

  describe 'share cards and language alternates' do
    it 'gives every public page Open Graph and Twitter tags with the default picture' do
      get '/dentists/almaty'

      expect(response.body).to include(
        '<meta property="og:url" content="http://www.example.com/dentists/almaty">',
        '<meta property="og:locale" content="ru_RU">',
        '<meta property="og:image" content="http://www.example.com/og-image.png">',
        '<meta name="twitter:card" content="summary_large_image">',
        '<link rel="alternate" hreflang="kk" href="http://www.example.com/kk/dentists/almaty">',
        '<link rel="alternate" hreflang="x-default" href="http://www.example.com/dentists/almaty">'
      )
      expect(meta('twitter:title', attribute: 'name')).to eq(title)
    end

    it 'ships the default picture' do
      expect(Rails.public_path.join('og-image.png')).to exist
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
    implants = Specialization.find_or_create_by!(name: 'Имплантолог')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 5,
                                     specializations: [specialization, implants])
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end
end
