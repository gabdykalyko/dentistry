# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/seeds/demo_data').to_s
require Rails.root.join('db/migrate/20261228170100_load_procedure_catalogue').to_s

RSpec.describe CatalogueSeeds, :aggregate_failures, type: :request do
  let(:entries) { ProcedureCatalogue::ENTRIES }

  def load_migration
    ActiveRecord::Migration.suppress_messages { LoadProcedureCatalogue.new.up }
  end

  it 'has a name in both languages, search words, a variant and a known category for every procedure' do
    expect(entries.size).to be_between(30, 45)
    expect(entries.map(&:slug).uniq.size).to eq(entries.size)
    expect(entries.map(&:name).uniq.size).to eq(entries.size)
    expect(entries).to all(have_attributes(name_kk: be_present, keywords: be_present, variants: be_present))
    expect(entries.map(&:category).uniq - Service::CATEGORIES.keys).to be_empty
    # The address is made from the name (Sluggable); the list states it for the code that links to it.
    expect(entries.map(&:slug)).to eq(entries.map { |entry| Slug.call(entry.name) })
  end

  it 'can be loaded again without duplicates and keeps what was edited' do
    described_class.services
    Service.find_by!(slug: 'udalenie-zuba').update!(name_kk: 'Өз атауы', keywords: 'свои слова', position: 99)

    expect { described_class.services }.not_to(change { [Service.count, ServiceVariant.count] })
    expect(Service.find_by!(slug: 'udalenie-zuba')).to have_attributes(name_kk: 'Өз атауы', keywords: 'свои слова',
                                                                       position: 99)
  end

  describe 'reaching a database that is already running' do
    let!(:old) do
      Service.create!(name: 'Лечение пульпита', category: 'Терапия').tap do |service|
        service.service_variants.create!(name: 'Под микроскопом', position: 1)
      end
    end
    let(:clinic) do
      Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000911',
                     email: 'catalogue@example.com', status: :approved)
    end
    let!(:price) do
      ClinicService.create!(clinic:, service: old, service_variant: old.service_variants.first, price_from: 31_000)
    end

    def dentist(telegram_id)
      user = User.create!(first_name: 'Врач', telegram_id:, password: 'password123')
      DentistProfile.create!(user:, status: :approved)
    end

    it 'adds the list, leaving addresses, prices and confirmed choices as they were' do
      confirmed = dentist(911_001).tap { |profile| profile.confirm_procedures!([old.id]) }
      unconfirmed = dentist(911_002)

      load_migration

      expect(Service.count).to eq(entries.size)
      expect(old.reload).to have_attributes(slug: 'lechenie-pulpita', category: 'Эндодонтия', name_kk: 'Пульпитті емдеу')
      expect(price.reload.price_from).to eq(31_000)
      expect(ClinicService.count).to eq(1)
      expect(confirmed.reload.services).to contain_exactly(old)
      expect(unconfirmed.reload.services.map(&:slug)).to include('konsultaciya-i-osmotr')
    end

    it 'leaves a database without procedures to db:seed' do
      price.destroy!
      old.destroy!

      load_migration

      expect(Service.count).to eq(0)
    end

    it 'prices the new procedures at demo clinics only where the demo is on' do
      allow(Rails.configuration.x).to receive(:demo_data).and_return(true)
      demo = Clinic.create!(id: DemoData.id(:clinic, 1), name: 'Демо', city: 'Алматы', address: 'ул. 1',
                            phone: '+70001000001', email: 'c@demo.invalid', status: :approved)

      load_migration

      expect(demo.clinic_services.map { |row| row.service.slug }).to include('udalenie-zuba', 'koronka-na-zub')
      expect(clinic.clinic_services.count).to eq(1)
      expect { DemoData::Prices.top_up! }.not_to change(ClinicService, :count)
    end
  end

  describe 'on the site' do
    before { described_class.services }

    def approved_dentist(telegram_id)
      user = User.create!(first_name: 'Врач', telegram_id:, password: 'password123')
      DentistProfile.create!(user:, status: :approved)
    end

    def found(query)
      Service.matching(query).map(&:slug)
    end

    it 'finds procedures by everyday words in either language' do
      expect(found('вырвать зуб')).to include('udalenie-zuba')
      expect(found('Почистить зубы')).to eq(['professionalnaya-chistka-zubov'])
      expect(found('зуб мудрости')).to include('udalenie-zuba-mudrosti')
      expect(found('пломба')).to include('lechenie-kariesa')
      expect(found('тіс жұлдыру')).to eq(['udalenie-zuba'])
      expect(found('ломба')).to be_empty
    end

    it 'tells a complaint from a procedure’s everyday words and from a name' do # rubocop:disable RSpec/ExampleLength
      therapist = approved_dentist(912_101)
      therapist.specializations << Specialization.create!(name: 'Терапевт', category: 'Терапия')
      surgeon = approved_dentist(912_102)
      clinic = Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000913',
                              email: 'words@example.com', status: :approved)
      ClinicMembership.create!(clinic:, dentist_profile: surgeon, status: :active)
      extraction = Service.find_by!(slug: 'udalenie-zuba')
      clinic.clinic_services.create!(service: extraction, service_variant: extraction.service_variants.first)
      surgeon.confirm_procedures!([extraction.id])

      expect(DentistProfile.search('зуб болит')).to contain_exactly(therapist)
      expect(DentistProfile.search('вырвать зуб')).to contain_exactly(surgeon)
      expect(DentistProfile.search('Врач')).to contain_exactly(therapist, surgeon)
    end

    it 'takes a query with pattern characters literally' do
      expect(found('(all')).to be_present
      expect(found('.*+[')).to be_empty
    end

    it 'shows a procedure without a guide, named in the language of the page' do
      get '/procedures/almaty/udalenie-zuba'
      expect(response.body).to include('Удаление зуба в Алматы')
      expect(response.body).not_to include('Стандарт')

      get '/kk/procedures/almaty/udalenie-zuba'
      expect(response.body).to include('Тісті жұлу')

      get '/kk/procedures/almaty'
      expect(response.body).to include('Балалар стоматологиясы', 'Тісті жұлу')
    end

    it 'does not print a second price of a visit beside the doctor’s own' do
      clinic = Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000912',
                              email: 'visit@example.com', status: :approved)
      visit = Service.find_by!(slug: 'konsultaciya-i-osmotr')
      clinic.clinic_services.create!(service: visit, service_variant: visit.service_variants.first, price_from: 4_000)
      profile = approved_dentist(912_001)
      membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active, consultation_price: 6_000)
      prices = -> { Dentists::Services::PriceList.for([membership], service_ids: Set[visit.id]).map(&:from) }

      expect(prices.call).to eq([6_000])
      membership.consultation_price = nil
      expect(prices.call).to eq([4_000])
    end

    it 'names procedures in the app’s language, with no text for the standard variant' do
      query = '{ services { slug name category serviceVariants { name } } }'
      post '/graphql', params: { query: }, headers: { 'X-Dentistry-Client' => 'mobile', 'X-Locale' => 'kk' }

      xray = response.parsed_body.dig('data', 'services').find { |service| service['slug'] == 'pricelnyy-rentgen-snimok' }
      expect(xray).to include('name' => 'Нысаналы рентген суреті', 'category' => 'Диагностика',
                              'serviceVariants' => [{ 'name' => '' }])
    end
  end
end
