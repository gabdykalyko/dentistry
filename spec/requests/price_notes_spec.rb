# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/seeds/demo_data').to_s
require Rails.root.join('db/migrate/20261228170100_load_procedure_catalogue').to_s

# The owner's decisions on the catalogue: a note beside a price, X-rays and CT
# listed by clinic, sedation, pulpitis without variants.
RSpec.describe 'Price notes and procedures listed by clinic', :aggregate_failures, type: :request do
  before { CatalogueSeeds.services }

  let(:clinic) { approved_clinic('Smile', '+77030000921') }

  def approved_clinic(name, phone, id: nil)
    Clinic.create!(id: id || SecureRandom.uuid, name:, city: 'Алматы', address: 'ул. Абая 10', phone:,
                   email: "#{phone.delete('+')}@example.com", status: :approved)
  end

  def price(slug, from, notes: nil, at: clinic)
    service = Service.find_by!(slug:)
    at.clinic_services.create!(service:, service_variant: service.service_variants.first, price_from: from, notes:)
  end

  def dentist(*slugs, telegram_id: 921_001)
    user = User.create!(first_name: 'Асель', telegram_id:, password: 'password123')
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active)
      profile.confirm_procedures!(Service.where(slug: slugs).ids)
    end
  end

  it 'keeps a note to one plain line of 120 characters' do
    row = price('lechenie-pulpita', 20_000, notes: "  под микроскопом\n+15 000 ₸ ")
    expect(row.notes).to eq('под микроскопом +15 000 ₸')

    row.notes = 'а' * 121
    expect(row).not_to be_valid
  end

  it 'prints the note, escaped, under the price on the clinic, dentist and procedure pages' do
    price('lechenie-pulpita', 20_000, notes: 'от 4 каналов <b>дороже</b>')
    profile = dentist('lechenie-pulpita')

    ["/clinic/#{clinic.id}", "/dentist/#{profile.id}", '/procedures/almaty/lechenie-pulpita'].each do |path|
      get path
      expect(response.body).to include('от 4 каналов &lt;b&gt;дороже&lt;/b&gt;'), path
    end
  end

  it 'does not pre-tick X-rays, CT or sedation for anyone' do
    profile = DentistProfile.create!(user: User.create!(first_name: 'Дана', telegram_id: 921_002, password: 'password123'))
    profile.suggest_procedures!
    slugs = profile.services.map(&:slug)

    expect(slugs).to include(Service::CONSULTATION)
    expect(slugs).not_to include('pricelnyy-rentgen-snimok', 'panoramnyy-snimok', 'kompyuternaya-tomografiya-kt',
                                 Service::SEDATION)
  end

  it 'lists the clinics on an X-ray’s page and in the sitemap, without asking for a dentist', :indexing do
    price('panoramnyy-snimok', 5_000, notes: 'снимок на диск')

    get '/procedures/almaty/panoramnyy-snimok'

    expect(response.body).to include('Клиники', clinic.name, 'снимок на диск', '5 000')
    get '/sitemap.xml'
    expect(response.body).to include('/procedures/almaty/panoramnyy-snimok')
  end

  it 'finds sedation by what patients call it, and points to clinics until a dentist offers it' do
    ['под наркозом', 'во сне', 'седация'].each do |query|
      expect(Service.matching(query).map(&:slug)).to eq([Service::SEDATION]), query
    end
    price(Service::SEDATION, 40_000)

    get '/procedures/almaty/lechenie-vo-sne-sedaciya'
    expect(response.body).to include('Выбрать клинику', clinic.name)

    get '/dentists/almaty', params: { query: 'под наркозом' }
    expect(response.body).to include('Где это делают: Лечение во сне (седация)')

    dentist(Service::SEDATION)
    get '/procedures/almaty/lechenie-vo-sne-sedaciya'
    expect(response.body).to include('Асель')
    expect(response.body).not_to include('Выбрать клинику')
  end

  it 'does not tell a clinic that nobody does its X-ray' do
    price('panoramnyy-snimok', 5_000)
    owner = User.create!(first_name: 'Ольга', telegram_id: 921_003, password: 'password123')
    ClinicAdmin.create!(clinic:, user: owner, status: :active, role: :owner)
    login_as(owner)

    get "/account/clinics/#{clinic.id}"

    expect(response.body).not_to include(I18n.t('my_clinics.nobody_does'))
  end

  describe 'pulpitis priced with variants before' do
    let(:pulpitis) { Service.find_by!(slug: 'lechenie-pulpita') }
    let(:microscope) { pulpitis.service_variants.create!(name: 'Под микроскопом', position: 1) }
    let(:motor) { pulpitis.service_variants.create!(name: 'Эндомотором', position: 2) }

    def old_price(at, variant, from, upto, notes = nil)
      at.clinic_services.create!(service: pulpitis, service_variant: variant, price_from: from, price_to: upto, notes:)
    end

    def load_migration
      ActiveRecord::Migration.suppress_messages { LoadProcedureCatalogue.new.up }
    end

    it 'folds a real clinic’s prices into one range and keeps what told them apart' do
      old_price(clinic, microscope, 30_000, 42_000)
      old_price(clinic, motor, 20_000, 28_000, 'две пломбы')

      load_migration

      expect(clinic.clinic_services.sole).to have_attributes(
        price_from: 20_000, price_to: 42_000, service_variant: have_attributes(name: ServiceVariant::STANDARD),
        notes: 'под микроскопом 30 000–42 000 ₸; эндомотором 20 000–28 000 ₸, две пломбы'
      )
      expect(pulpitis.service_variants.reload.map(&:name)).to eq([ServiceVariant::STANDARD])
      expect { load_migration }.not_to(change { ClinicService.pluck(:price_from, :price_to, :notes) })
    end

    it 'gives a demo clinic the range without that list' do
      demo = approved_clinic('Демо', '+70001000001', id: DemoData.id(:clinic, 1))
      old_price(demo, microscope, 30_000, 42_000)
      old_price(demo, motor, 37_500, 52_500)

      load_migration

      expect(demo.clinic_services.sole).to have_attributes(price_from: 30_000, price_to: 52_500, notes: nil)
      expect(ClinicService.where.not(service_variant_id: ServiceVariant.select(:id))).to be_empty
    end
  end
end
