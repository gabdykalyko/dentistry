# frozen_string_literal: true

require 'rails_helper'

# Findings of the QA run of 2026-12-28 that are one page or one rule each.
RSpec.describe 'QA findings', type: :request do
  def clinic(city: 'Алматы', name: 'Smile City')
    Clinic.create!(name:, city:, address: 'ул. Абая 10', phone: '+77030000303',
                   email: 'qa@example.com', status: :approved)
  end

  def doctor(at:, speciality:, first_name: 'Марат', last_name: 'Нур')
    user = User.create!(first_name:, last_name:, password: 'password123', telegram_id: next_telegram_id)
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      profile.specializations << Specialization.find_or_create_by!(name: speciality)
      ClinicMembership.create!(clinic: at, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end

  def offer(at, name: 'Установка импланта', category: 'Имплантология', from: 100_000)
    service = Service.find_or_create_by!(name:) { |record| record.category = category }
    ClinicService.create!(clinic: at, service:, price_from: from)
    service
  end

  describe 'legal pages' do
    it 'keeps every point of the texts a sentence, in both languages' do
      %i[ru kk].product(%w[privacy terms consent case_consent]).each do |locale, document|
        points = []
        walk = lambda do |node|
          case node
          when Hash then node.each { |key, value| %i[items lines].include?(key) ? points.concat(value) : walk.call(value) }
          when Array then node.each { |value| walk.call(value) }
          end
        end
        walk.call(I18n.t(document, locale:))
        expect(points).to all(be_a(String)), "#{locale}.#{document}"
      end
    end

    it 'reads grammatically with no legal entity set, and promises no name editing' do
      get '/terms'
      expect(response.body).to include('вы и владелец сервиса StomDoc')
      get '/consent'
      expect(response.body).to include('Оператор, которому вы даёте согласие, — владелец сервиса StomDoc')
      get '/privacy'
      expect(response.body).not_to include('можно изменить в кабинете', '=&gt;')
    end
  end

  describe 'procedures and specialities' do
    let(:city_clinic) { clinic }
    let!(:orthodontist) { doctor(at: city_clinic, speciality: 'Ортодонт', first_name: 'Алия', last_name: 'Серик') }
    let!(:implant) { offer(city_clinic) }

    it 'lists a procedure only for those whose speciality does it' do
      surgeon = doctor(at: city_clinic, speciality: 'Имплантолог')

      expect(DentistProfile.offering_service_slug(implant.slug)).to contain_exactly(surgeon)
      expect(DentistProfile.search('имплант')).to contain_exactly(surgeon)
    end

    it 'keeps it off the price table of a dentist who does not do it' do
      get "/dentist/#{orthodontist.id}"

      expect(response.body).not_to include('Установка импланта')
    end

    it 'finds a dentist surname first' do
      surgeon = doctor(at: city_clinic, speciality: 'Хирург')

      expect(DentistProfile.search('Нур Марат')).to contain_exactly(surgeon)
    end

    it 'hides a problem nobody in the city treats, on the site and for the app' do
      astana = clinic(city: 'Астана', name: 'Astana')
      doctor(at: astana, speciality: 'Хирург')
      Specialization.find_or_create_by!(name: 'Имплантолог')

      get '/'
      links = response.parsed_body.css('nav[aria-labelledby="home-problems"] a').map(&:text).join

      expect(links).to include('Исправить прикус')
      expect(links).not_to include('Удалить зуб')
      expect(links).not_to include('Поставить имплант')

      body = graphql_request(query: 'query($c: String) { specializations(citySlug: $c) { name } services(citySlug: $c) { name } }',
                             variables: { c: 'almaty' })
      expect(body.dig('data', 'specializations').pluck('name')).to eq(['Ортодонт'])
      expect(body.dig('data', 'services')).to be_empty
    end
  end

  describe 'a procedure guide' do
    let!(:service) do
      Service.create!(name: 'Лечение кариеса', category: 'Терапия', guide_about_ru: 'Непроверенный текст гида')
    end

    it 'is not public until a dentist has checked it' do
      get "/procedures/almaty/#{service.slug}"
      expect(response.body).not_to include('Непроверенный текст гида')

      service.update!(guide_reviewed_at: Time.current)
      get "/procedures/almaty/#{service.slug}"
      expect(response.body).to include('Непроверенный текст гида')
    end
  end

  describe 'addresses nobody has' do
    it 'answers 404, not the front page' do
      %w[/.env /.git /kk/.env].each do |path|
        get path
        expect(response).to have_http_status(:not_found), path
      end
    end

    it 'answers 404 for an unknown city while the catalogue is empty' do
      %w[/dentists/astana /dentists/zzz].each do |path|
        get path
        expect(response).to have_http_status(:not_found), path
      end
      get '/dentists/almaty'
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'prices' do
    it 'refuses a range that ends below where it starts' do
      owner = User.create!(first_name: 'Ольга', password: 'password123')
      own = clinic
      ClinicAdmin.create!(clinic: own, user: owner, status: :active, role: :owner)
      variant = Service.create!(name: 'Пломба', category: 'Терапия').service_variants.create!(name: 'Свет', position: 1)
      login_as(owner)

      post "/account/clinics/#{own.id}/prices",
           params: { clinic_service: { service_variant_id: variant.id, price_from: '30000', price_to: '20000' } }
      follow_redirect!

      expect(own.clinic_services).to be_empty
      expect(response.body).to include('не может быть меньше')
    end
  end

  describe 'files that are not photos' do
    let(:profile) { DentistProfile.create!(user: User.create!(first_name: 'Врач', password: 'password123'), status: :approved) }

    def truncated
      image = Vips::Image.gaussnoise(400, 300).cast(:uchar).write_to_buffer('.jpg')
      image.byteslice(0, image.bytesize / 3)
    end

    it 'refuses a text file named .jpg and a cut-off JPEG, without an error page' do
      ['not a picture at all', truncated].each do |bytes|
        login_as(profile.user)
        patch '/account/photo', params: { dentist_profile: { photo: photo_upload(bytes, filename: 'fake.jpg') } }

        expect(response.status).to be < 500
        expect(profile.reload.photo).not_to be_attached
      end
    end

    it 'refuses them as case photos' do
      ['not a picture at all', truncated].each do |bytes|
        photo = CasePhoto.new(stage: 'before', view: 'front')
        photo.image.attach(Dentists::Services::CasePhoto.prepare(photo_upload(bytes, filename: 'fake.jpg')))
        photo.valid?

        expect(photo.errors.details[:image]).to include(error: :invalid_type)
      end
    end
  end
end
