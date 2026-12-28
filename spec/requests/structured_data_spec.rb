# frozen_string_literal: true

require 'rails_helper'

# The rating we already compute only becomes stars in a search result if the
# page says, in a machine-readable way, what it is about.
RSpec.describe 'Structured data', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'Дружелюбная клиника', city: 'Алматы',
      district: 'Бостандыкский район', address: 'ул. Абая 10',
      phone: '+77030000100', email: 'ld@example.com', status: :approved
    )
  end
  let!(:specialization) { Specialization.create!(name: 'Ортодонт') }
  let!(:dentist) do
    user = User.create!(
      phone: '+77030000101', email: 'ld-dentist@example.com', first_name: 'Aruzhan', last_name: 'Saparova',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 9, bio: 'Ставит брекеты',
                                     specializations: [specialization])
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active, consultation_price: 12_000,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end
  let!(:patient) do
    User.create!(
      phone: '+77030000102', email: 'ld-patient@example.com', first_name: 'Дана',
      password: 'password123', password_confirmation: 'password123'
    )
  end

  def blocks
    response.body.scan(%r{<script type="application/ld\+json">(.*?)</script>}m).flatten.map { |raw| JSON.parse(raw) }
  end

  def typed(type)
    blocks.find { |block| Array(block['@type']).include?(type) }
  end

  def leave_review(rating:, body: nil, reviewable: dentist)
    appointment = Appointment.create!(patient:, dentist_profile: dentist, clinic:,
                                      requested_at: 3.days.ago, status: :completed)
    Review.create!(author: patient, appointment:, reviewable:, rating:, body:)
  end

  describe 'a dentist profile' do
    it 'describes the dentist, the address and the price' do
      get "/dentist/#{dentist.id}"

      data = typed('Dentist')
      expect(data).to include('@type' => %w[Dentist Physician], 'name' => 'Aruzhan Saparova',
                              'medicalSpecialty' => 'https://schema.org/Dentistry', 'knowsAbout' => ['Ортодонт'],
                              'priceRange' => 'от 12 000 ₸')
      expect(data['address'].first).to include(
        'addressLocality' => 'Алматы',
        'addressRegion' => 'Бостандыкский район',
        'streetAddress' => 'ул. Абая 10',
        'addressCountry' => 'KZ'
      )
    end

    it 'omits the rating entirely until somebody has reviewed' do
      get "/dentist/#{dentist.id}"

      data = typed('Dentist')
      expect(data).not_to have_key('aggregateRating')
      expect(data).not_to have_key('review')
    end

    it 'carries the rating and the reviews once they exist' do
      leave_review(rating: 5, body: 'Аккуратно и без боли')

      get "/dentist/#{dentist.id}"

      data = typed('Dentist')
      expect(data['aggregateRating']).to include('ratingValue' => 5.0, 'reviewCount' => 1, 'bestRating' => 5)
      expect(data['review'].first).to include('reviewBody' => 'Аккуратно и без боли')
      expect(data['review'].first['author']).to include('name' => 'Дана')
    end

    it 'leaves a hidden review out of both the rating and the list' do
      leave_review(rating: 1, body: 'Грубо').update!(status: :rejected)

      get "/dentist/#{dentist.id}"

      data = typed('Dentist')
      expect(data).not_to have_key('aggregateRating')
      expect(response.body).not_to include('Грубо')
    end

    it 'says where the page sits' do
      get "/dentist/#{dentist.id}"

      crumbs = typed('BreadcrumbList')
      expect(crumbs['itemListElement'].pluck('name')).to eq(['Главная', 'Стоматологи, Алматы', 'Aruzhan Saparova'])
    end
  end

  describe 'a clinic profile' do
    it 'describes the clinic with its hours' do
      OpeningHour.create!(clinic:, weekday: 1, opens_at: '09:00', closes_at: '20:00')

      get "/clinic/#{clinic.id}"

      data = typed('Dentist')
      expect(data['name']).to eq('Smile City')
      expect(data['telephone']).to eq('+77030000100')
      expect(data['openingHoursSpecification'].first).to include(
        'dayOfWeek' => 'https://schema.org/Monday', 'opens' => '09:00', 'closes' => '20:00'
      )
    end

    it 'carries a review left about the clinic itself' do
      leave_review(rating: 4, reviewable: clinic)

      get "/clinic/#{clinic.id}"

      data = typed('Dentist')
      expect(data['aggregateRating']).to include('ratingValue' => 4.0)
    end

    it 'is a medical clinic with a point on the map and a price' do
      clinic.update!(latitude: 43.2389, longitude: 76.8897)
      service = Service.create!(name: 'Лечение кариеса', category: 'Терапия')
      ClinicService.create!(clinic:, service:, price_from: 15_000)

      get "/clinic/#{clinic.id}"

      data = typed('MedicalClinic')
      expect(data['@type']).to eq(%w[Dentist MedicalClinic])
      expect(data['geo']).to eq('@type' => 'GeoCoordinates', 'latitude' => 43.2389, 'longitude' => 76.8897)
      expect(data['priceRange']).to eq('от 15 000 ₸')
    end

    it 'leaves geo out for a clinic not on the map' do
      get "/clinic/#{clinic.id}"

      expect(typed('MedicalClinic')).not_to have_key('geo')
    end
  end

  describe 'a procedure page' do
    let!(:service) do
      Service.create!(name: 'Лечение кариеса', category: 'Терапия',
                      guide_about_ru: 'Кариес — разрушение эмали.', guide_stages_ru: "1. Осмотр\n2. Пломба",
                      guide_faq_ru: "Больно ли?\nНет, под анестезией.", guide_reviewed_at: Time.current)
    end

    before { ClinicService.create!(clinic:, service:, price_from: 15_000) }

    it 'describes the procedure, its questions and where it sits' do
      get '/procedures/almaty/lechenie-kariesa'

      procedure = typed('MedicalProcedure')
      expect(procedure).to include('name' => 'Лечение кариеса', 'description' => 'Кариес — разрушение эмали.',
                                   'howPerformed' => 'Осмотр Пломба',
                                   'url' => 'http://www.example.com/procedures/almaty/lechenie-kariesa')
      expect(typed('FAQPage')['mainEntity'].first).to include('name' => 'Больно ли?')
      expect(typed('BreadcrumbList')['itemListElement'].pluck('name')).to eq(['Главная', 'Процедуры', 'Лечение кариеса'])
    end
  end

  describe 'a journal article' do
    it 'is an Article from the site, at the address in its own language' do
      post = Post.create!(kind: :article, title: 'Кариес: что это', summary: 'Коротко о кариесе', status: :published,
                          reviewed_by_dentist: dentist, body: '<p>Текст</p>')

      get "/kk/journal/#{post.slug}"

      article = typed('Article')
      expect(article).to include('headline' => 'Кариес: что это', 'description' => 'Коротко о кариесе', 'inLanguage' => 'ru',
                                 'mainEntityOfPage' => "http://www.example.com/journal/#{post.slug}")
      expect(article['publisher']).to include('@type' => 'Organization', 'name' => 'StomDoc')
      expect(article['datePublished']).to be_present
      expect(response.body).to include(%(<link rel="canonical" href="http://www.example.com/journal/#{post.slug}">))
      expect(response.body).not_to include('hreflang="kk"')
    end
  end

  describe 'the front page' do
    it 'describes the site and how to search it' do
      get '/'

      site = typed('WebSite')
      expect(site['potentialAction']['target']['urlTemplate'])
        .to eq('http://www.example.com/dentists/almaty?query={search_term_string}')
    end
  end

  # Every block on every public page type: valid JSON, a context, a type, and
  # no property schema.org does not know for that type (spec/support/schema_org.rb).
  describe 'against the schema.org vocabulary' do
    it 'uses only properties the types define' do
      leave_review(rating: 5, body: 'Хорошо')
      clinic.update!(latitude: 43.2, longitude: 76.9)
      service = Service.create!(name: 'Лечение кариеса', category: 'Терапия', guide_about_ru: 'О кариесе',
                                guide_faq_ru: "Вопрос?\nОтвет.")
      ClinicService.create!(clinic:, service:, price_from: 15_000)
      post = Post.create!(kind: :article, title: 'Кариес', status: :published, reviewed_by_dentist: dentist)

      ['/', "/dentist/#{dentist.id}", "/clinic/#{clinic.id}", '/procedures/almaty/lechenie-kariesa',
       '/dentists/almaty/ortodont', '/clinics/almaty', '/procedures/almaty', "/journal/#{post.slug}"].each do |path|
        get path
        expect(blocks).not_to be_empty, path
        blocks.each do |block|
          expect(block['@context']).to eq('https://schema.org')
          expect(SchemaOrg.unknown_properties(block)).to be_empty, "#{path}: #{SchemaOrg.unknown_properties(block)}"
        end
      end
    end
  end

  describe 'a landing page' do
    it 'says where it sits, city and speciality included' do
      get '/dentists/almaty/ortodont'

      crumbs = typed('BreadcrumbList')
      expect(crumbs['itemListElement'].pluck('name')).to eq(['Главная', 'Стоматологи, Алматы', 'Ортодонт'])
    end
  end

  it 'cannot be escaped by review text' do
    leave_review(rating: 5, body: '</script><script>alert(1)</script>')

    get "/dentist/#{dentist.id}"

    expect(response.body).not_to include('<script>alert(1)</script>')
    expect { blocks }.not_to raise_error
  end
end
