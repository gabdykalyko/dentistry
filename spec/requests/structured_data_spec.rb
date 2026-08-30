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

  def leave_review(rating:, body: nil, reviewable: dentist)
    appointment = Appointment.create!(patient:, dentist_profile: dentist, clinic:,
                                      requested_at: 3.days.ago, status: :completed)
    Review.create!(author: patient, appointment:, reviewable:, rating:, body:)
  end

  describe 'a dentist profile' do
    it 'describes the dentist, the address and the price' do
      get "/dentist/#{dentist.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data['name']).to eq('Aruzhan Saparova')
      expect(data['medicalSpecialty']).to eq(['Ортодонт'])
      expect(data['priceRange']).to eq('от 12000 KZT')
      expect(data['address'].first).to include(
        'addressLocality' => 'Алматы',
        'addressRegion' => 'Бостандыкский район',
        'streetAddress' => 'ул. Абая 10',
        'addressCountry' => 'KZ'
      )
    end

    it 'omits the rating entirely until somebody has reviewed' do
      get "/dentist/#{dentist.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data).not_to have_key('aggregateRating')
      expect(data).not_to have_key('review')
    end

    it 'carries the rating and the reviews once they exist' do
      leave_review(rating: 5, body: 'Аккуратно и без боли')

      get "/dentist/#{dentist.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data['aggregateRating']).to include('ratingValue' => 5.0, 'reviewCount' => 1, 'bestRating' => 5)
      expect(data['review'].first).to include('reviewBody' => 'Аккуратно и без боли')
      expect(data['review'].first['author']).to include('name' => 'Дана')
    end

    it 'leaves a hidden review out of both the rating and the list' do
      leave_review(rating: 1, body: 'Грубо').update!(status: :rejected)

      get "/dentist/#{dentist.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data).not_to have_key('aggregateRating')
      expect(response.body).not_to include('Грубо')
    end

    it 'says where the page sits' do
      get "/dentist/#{dentist.id}"

      crumbs = blocks.find { |block| block['@type'] == 'BreadcrumbList' }
      expect(crumbs['itemListElement'].pluck('name')).to eq(['Главная', 'Стоматологи, Алматы', 'Aruzhan Saparova'])
    end
  end

  describe 'a clinic profile' do
    it 'describes the clinic with its hours' do
      OpeningHour.create!(clinic:, weekday: 1, opens_at: '09:00', closes_at: '20:00')

      get "/clinic/#{clinic.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data['name']).to eq('Smile City')
      expect(data['telephone']).to eq('+77030000100')
      expect(data['openingHoursSpecification'].first).to include(
        'dayOfWeek' => 'https://schema.org/Monday', 'opens' => '09:00', 'closes' => '20:00'
      )
    end

    it 'carries a review left about the clinic itself' do
      leave_review(rating: 4, reviewable: clinic)

      get "/clinic/#{clinic.id}"

      data = blocks.find { |block| block['@type'] == 'Dentist' }
      expect(data['aggregateRating']).to include('ratingValue' => 4.0)
    end
  end

  describe 'a landing page' do
    it 'says where it sits, city and speciality included' do
      get '/dentists/almaty/ortodont'

      crumbs = blocks.find { |block| block['@type'] == 'BreadcrumbList' }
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
