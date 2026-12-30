# frozen_string_literal: true

require 'rails_helper'

# A clinic on the site (ADR 0002): registering one, its card, its prices and
# its team. The same rules as the app's mutations, through the same services.
RSpec.describe 'Clinic cabinet', type: :request do
  let(:owner) { User.create!(first_name: 'Гульнара', last_name: 'Админова', telegram_id: 670_101, password: 'password123') }
  let(:stranger) { User.create!(first_name: 'Ерлан', last_name: 'Чужой', telegram_id: 670_102, password: 'password123') }
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000410',
                   email: 'clinic-cabinet@example.com', status: :approved).tap do |record|
      ClinicAdmin.create!(clinic: record, user: owner, invited_by: owner, status: :active, invited_at: Time.current,
                          accepted_at: Time.current)
    end
  end
  let!(:variant) do
    service = Service.create!(name: 'Имплантация', slug: 'implantaciya', category: 'surgery')
    ServiceVariant.create!(service:, name: 'Osstem', position: 1)
  end

  def doctor(first_name, telegram_id)
    DentistProfile.create!(user: User.create!(first_name:, last_name: 'Врачева', telegram_id:, password: 'password123'),
                           status: :approved)
  end

  describe 'registering a clinic' do
    it 'asks a stranger to sign in on the page itself' do
      get '/account/clinics/new'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-island="sign-in-button"')
    end

    it 'registers it for moderation and makes the person its admin' do
      login_as(stranger)

      post '/account/clinics', params: { clinic: { name: 'Dental Lux', city: 'Алматы', address: 'Достык 5',
                                                   phone: '+77030000411', email: 'lux@example.com', whatsapp: '8 701 000 00 11' } }

      created = Clinic.find_by(name: 'Dental Lux')
      expect(response).to redirect_to("/account/clinics/#{created.id}")
      expect(created).to be_pending
      expect(created.whatsapp).to eq('+77010000011')
      expect(stranger.reload.can_manage_clinic?(created)).to be(true)
    end

    it 'shows what is wrong in the page language and keeps what was typed' do
      login_as(stranger)

      post '/kk/account/clinics', params: { clinic: { name: 'Dental Lux', city: 'Алматы', address: '', phone: '+77030000411',
                                                      email: 'lux@example.com', whatsapp: '123' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('WhatsApp нөмірі', '«Мекенжай» өрісін тексеріңіз', 'Dental Lux')
      expect(Clinic.where(name: 'Dental Lux')).to be_empty
      expect(stranger.clinic_admins).to be_empty
    end
  end

  describe 'the list and the page' do
    it "lists only the person's clinics, with who waits to join" do
      ClinicMembership.create!(clinic:, dentist_profile: doctor('Асель', 670_103), status: :pending_clinic,
                               confirmed_by_dentist_at: Time.current)
      login_as(owner)

      get '/account/clinics'

      expect(response.body).to include('Smile City', '1 просится в команду', "/account/clinics/#{clinic.id}")
    end

    it "keeps another person's clinic closed" do
      login_as(stranger)

      get "/account/clinics/#{clinic.id}"
      expect(response).to redirect_to('/account/clinics')

      patch "/account/clinics/#{clinic.id}", params: { clinic: { name: 'Захвачено' } }
      expect(clinic.reload.name).to eq('Smile City')
    end

    it 'changes the card' do
      login_as(owner)

      card = { name: 'Smile City Plus', city: 'Алматы', address: 'ул. Абая 12', phone: '+77030000410',
               email: 'clinic-cabinet@example.com', whatsapp: '' }
      patch "/account/clinics/#{clinic.id}", params: { clinic: card }

      expect(response).to redirect_to("/account/clinics/#{clinic.id}")
      expect(clinic.reload).to have_attributes(name: 'Smile City Plus', address: 'ул. Абая 12')
    end
  end

  describe 'prices' do
    it 'adds a price, changes it by adding the same procedure again, and removes it' do
      login_as(owner)

      post "/account/clinics/#{clinic.id}/prices",
           params: { clinic_service: { service_variant_id: variant.id, price_from: '150 000', price_to: '' } }
      expect(response).to redirect_to("/account/clinics/#{clinic.id}")
      post "/account/clinics/#{clinic.id}/prices",
           params: { clinic_service: { service_variant_id: variant.id, price_from: '180000', notes: 'с коронкой' } }

      price = clinic.clinic_services.sole
      expect(price).to have_attributes(price_from: 180_000, price_to: nil, notes: 'с коронкой')

      get "/account/clinics/#{clinic.id}"
      expect(response.body).to include('Имплантация · Osstem', '180 000 ₸', 'с коронкой')
      # One tap on «Удалить» asks first, naming the price.
      remove = response.parsed_body.at_css('#prices li form[data-turbo-confirm]')
      expect(remove['data-turbo-confirm']).to start_with('Удалить цену «Имплантация · Osstem»?')

      delete "/account/clinics/#{clinic.id}/prices/#{price.id}"
      expect(clinic.clinic_services).to be_empty
    end

    it "refuses someone else's clinic" do
      price = ClinicService.create!(clinic:, service: variant.service, service_variant: variant, price_from: 100)
      login_as(stranger)

      post "/account/clinics/#{clinic.id}/prices", params: { clinic_service: { service_variant_id: variant.id, price_from: '1' } }
      delete "/account/clinics/#{clinic.id}/prices/#{price.id}"

      expect(price.reload.price_from).to eq(100)
    end
  end

  describe 'the team' do
    it 'accepts a doctor who asked to join and takes another off the team' do
      asking = ClinicMembership.create!(clinic:, dentist_profile: doctor('Асель', 670_104), status: :pending_clinic,
                                        confirmed_by_dentist_at: Time.current)
      working = ClinicMembership.create!(clinic:, dentist_profile: doctor('Дина', 670_105), status: :active,
                                         confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
      login_as(owner)

      get "/account/clinics/#{clinic.id}"
      expect(response.body).to include('Асель Врачева', 'Просится в клинику', 'Убрать Дина Врачева из клиники?')

      patch "/account/memberships/#{asking.id}", params: { approve: '1' }
      expect(asking.reload).to be_active

      delete "/account/memberships/#{working.id}"
      expect(response).to redirect_to("/account/clinics/#{clinic.id}")
      expect(ClinicMembership.exists?(working.id)).to be(false)
    end

    it 'lets nobody else take a doctor off' do
      working = ClinicMembership.create!(clinic:, dentist_profile: doctor('Дина', 670_106), status: :active,
                                         confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
      login_as(stranger)

      delete "/account/memberships/#{working.id}"

      expect(response).to redirect_to('/account/clinics')
      expect(working.reload).to be_active
    end
  end

  # The clinic's pages are for its admins; a patient's cabinet does not offer
  # to register one (the footer's «Врачам и клиникам» does).
  it 'puts the clinic pages in the cabinet menu of its admins only' do
    login_as(owner)

    get '/account'
    expect(response.body).to include('href="/account/clinics"')

    login_as(stranger)
    get '/kk/account'
    expect(response.body).not_to include('href="/kk/account/clinics"', 'href="/kk/account/clinics/new"')
  end
end
