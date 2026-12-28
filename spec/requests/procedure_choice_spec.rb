# frozen_string_literal: true

require 'rails_helper'

# The doctor says which procedures they do; specialities only suggest.
RSpec.describe 'A doctor’s procedures', type: :request do
  def person(name, telegram_id)
    User.create!(first_name: name, telegram_id:, password: 'password123')
  end

  def speciality(slug, name)
    Specialization.find_by(slug:) || Specialization.create!(name:, slug:, category: name)
  end

  let!(:clinic) do
    Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000411',
                   email: 'choice@example.com', status: :approved).tap do |record|
      ClinicAdmin.create!(clinic: record, user: person('Ольга', 673_001), status: :active, role: :owner)
    end
  end
  let!(:implant) { offer('Установка импланта', 'Имплантология', 200_000) }
  let!(:extraction) { offer('Удаление зуба', 'Хирургия', 15_000) }

  def offer(name, category, price)
    Service.create!(name:, category:).tap { |service| ClinicService.create!(clinic:, service:, price_from: price) }
  end

  def doctor(name, telegram_id, *slugs)
    names = { 'hirurg' => 'Хирург', 'implantolog' => 'Имплантолог', 'ortodont' => 'Ортодонт' }
    profile = DentistProfile.create!(user: person(name, telegram_id), status: :approved)
    profile.specializations = slugs.map { |slug| speciality(slug, names.fetch(slug)) }
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active)
    profile
  end

  def listed(service)
    get "/procedures/almaty/#{service.slug}"
    response.body
  end

  it 'ticks in advance what the specialities suggest, without implants for a plain surgeon' do
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    implantologist = doctor('Имран', 673_003, 'implantolog')

    expect(surgeon.services).to contain_exactly(extraction)
    expect(implantologist.services).to contain_exactly(extraction, implant)
    expect(surgeon).not_to be_procedures_confirmed
  end

  it 'offers nothing through a clinic that did not pass moderation' do
    doctor('Имран', 673_009, 'implantolog')
    clinic.update!(status: :rejected)

    expect(DentistProfile.offering_service_slug(implant.slug)).to be_empty
  end

  it 'follows the specialities and new catalogue entries only until the doctor has answered' do
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    surgeon.specializations = [speciality('ortodont', 'Ортодонт')]
    expect(surgeon.services).to be_empty
    braces = Service.create!(name: 'Брекеты', category: 'Ортодонтия')
    expect(surgeon.services.reload).to contain_exactly(braces)

    surgeon.confirm_procedures!([implant.id])
    surgeon.specializations = [speciality('hirurg', 'Хирург')]
    Service.create!(name: 'Элайнеры', category: 'Ортодонтия')

    expect(surgeon.services.reload).to contain_exactly(implant)
  end

  it 'lets the doctor tick anything, and every list follows the choice', :aggregate_failures do
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    expect(listed(implant)).not_to include('Хасан')

    login_as(surgeon.user)
    patch '/account/procedures', params: { service_ids: [implant.id] }

    expect(response).to redirect_to('/account/procedures')
    expect(surgeon.reload).to be_procedures_confirmed
    expect(listed(implant)).to include('Хасан')
    expect(listed(extraction)).not_to include('Хасан')
    expect(DentistProfile.search('имплант')).to contain_exactly(surgeon)

    get "/dentist/#{surgeon.id}"
    expect(response.body).to include('Установка импланта')
    expect(response.body).not_to include('Удаление зуба')

    get '/'
    expect(response.body).to include("/procedures/almaty/#{implant.slug}")
    post '/graphql', params: { query: '{ services(citySlug: "almaty") { name } }' }, as: :json
    expect(response.parsed_body.dig('data', 'services')).to eq([{ 'name' => 'Установка импланта' }])
  end

  it 'keeps a price nobody does on the clinic’s page only' do
    doctor('Хасан', 673_002, 'hirurg')

    expect(Dentists::Services::ProcedureOffers.new(service: implant, city_slug: 'almaty').city_range).to be_nil
    get "/clinic/#{clinic.id}"
    expect(response.body).to include('Установка импланта')
  end

  it 'reminds the doctor until they confirm, and pre-ticks the suggestion' do
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    login_as(surgeon.user)

    get '/account'
    expect(response.body).to include('Проверьте, какие процедуры вы делаете')
    get '/account/procedures'
    ticked = response.parsed_body.css('input[name="service_ids[]"][checked]').pluck('value')
    expect(ticked).to eq([extraction.id])

    patch '/account/procedures'
    get '/account'
    expect(response.body).not_to include('Проверьте, какие процедуры вы делаете')
    expect(surgeon.services.reload).to be_empty
  end

  it 'shows the clinic what its doctors do, and a priced procedure nobody does' do
    doctor('Хасан', 673_002, 'hirurg')
    login_as(clinic.admins.first)

    get "/account/clinics/#{clinic.id}"

    expect(response.body).to include('Процедуры врача: 1', 'врач ещё не подтвердил'.upcase_first)
    expect(response.body.scan('Ни один врач клиники не отметил').size).to eq(1)
    expect(response.body).not_to include('service_ids')
  end

  it 'is the doctor’s own page: a stranger and a patient are sent away' do
    get '/account/procedures'
    expect(response).to redirect_to('/account')

    login_as(person('Пациент', 673_009))
    patch '/account/procedures', params: { service_ids: [implant.id] }

    expect(response).to redirect_to('/account/doctor')
    expect(DentistService.count).to eq(0)
  end

  it 'takes a case for a procedure the doctor does not tick' do
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    login_as(surgeon.user)

    get '/account/cases/new'

    expect(response.body).to include('Установка импланта')
  end

  it 'backfills existing doctors with the suggestion' do
    require Rails.root.join('db/migrate/20261228160100_suggest_procedures_to_dentists')
    surgeon = doctor('Хасан', 673_002, 'hirurg')
    DentistService.delete_all

    ActiveRecord::Migration.suppress_messages { 2.times { SuggestProceduresToDentists.new.up } }

    expect(surgeon.services.reload).to contain_exactly(extraction)
  end

  it 'finds cards with the same number of queries for one doctor or many' do
    counts = [1, 4].map do |number|
      number.times { |index| doctor("Врач#{number}#{index}", 674_000 + (number * 10) + index, 'implantolog') }
      queries = 0
      count = ->(*, payload) { queries += 1 unless payload[:cached] || payload[:name] == 'SCHEMA' }
      ActiveSupport::Notifications.subscribed(count, 'sql.active_record') { listed(implant) }
      queries
    end

    expect(counts.last).to be <= counts.first
  end
end
