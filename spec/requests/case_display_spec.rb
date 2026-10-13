# frozen_string_literal: true

require 'rails_helper'

# Published cases are shown where a patient decides: on the profile, with the
# same view before and after side by side; on the procedure's page; and as a
# count on the card in every list.
RSpec.describe 'Clinical cases on the site', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000501', email: 'display@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000502', email: 'display-dentist@example.com', first_name: 'Динара', last_name: 'Омар',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 12)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end
  let!(:implant) { Service.create!(name: 'Установка импланта', category: 'Имплантология') }
  let!(:caries) { Service.create!(name: 'Лечение кариеса', category: 'Терапия') }

  def publish(title, service:, status: :approved, photos: [%w[before left], %w[after left], %w[during left]])
    dentist_case = DentistCase.create!(dentist_profile: dentist, title:, service:, status:, visits_count: 2)
    photos.each_with_index do |(stage, view), position|
      photo = dentist_case.photos.build(stage:, view:, position:)
      photo.image.attach(io: StringIO.new(jpeg_with_exif), filename: "p#{position}.jpg", content_type: 'image/jpeg')
      photo.save!
    end
    dentist_case
  end

  before { ClinicService.create!(clinic:, service: implant, price_from: 200_000) }

  describe 'the profile' do
    it 'puts the same view before and after side by side, with the stages in between' do
      publish('Имплант слева', service: implant)

      get "/dentist/#{dentist.id}"

      expect(response.body).to include('id="cases"', 'Имплант слева', '2 визита')
      expect(response.body).to include('alt="До, Слева"', 'alt="После, Слева"', 'alt="В процессе, Слева"')
      expect(response.body).to include('href="/procedures/almaty/ustanovka-implanta"')
    end

    it 'filters by procedure without JavaScript' do
      publish('Имплант слева', service: implant)
      publish('Кариес справа', service: caries, photos: [%w[before right], %w[after right]])

      get "/dentist/#{dentist.id}", params: { procedure: 'lechenie-kariesa' }

      section = response.body[%r{<section id="cases".*?</section>}m]
      expect(section).to include('Кариес справа')
      expect(section).not_to include('Имплант слева')
    end

    it 'shows nothing that has not passed moderation' do
      publish('На проверке', service: implant, status: :pending)

      get "/dentist/#{dentist.id}"

      expect(response.body).not_to include('На проверке', 'id="cases"')
    end
  end

  it 'shows the procedure\'s cases on its page, with who did them' do
    publish('Имплант слева', service: implant)

    get '/procedures/almaty/ustanovka-implanta'

    expect(response.body).to include('Работы врачей: Установка импланта', 'Имплант слева', 'Динара Омар')
  end

  it 'counts published cases on the card' do
    publish('Первая', service: implant)
    publish('Вторая', service: implant)
    publish('Не считается', service: implant, status: :rejected)

    get '/dentists/almaty'

    expect(response.body).to include("href=\"/dentist/#{dentist.id}#cases\"", '2 работы')
  end
end
