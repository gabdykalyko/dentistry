# frozen_string_literal: true

require 'rails_helper'

# What patients compare dentists by: education, courses and certificates, the
# languages of the appointment, whether they see children, and what each
# procedure costs. The dentist fills these in at /account/details; the price
# list comes from their clinics.
RSpec.describe 'Dentist details', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
                   phone: '+77030003001', email: 'details@example.com', status: :approved)
  end
  let(:dentist_user) { User.create!(first_name: 'Айгуль', last_name: 'Сер', password: 'password123') }
  let!(:dentist) do
    profile = DentistProfile.create!(user: dentist_user, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active, consultation_price: 7_000,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end

  describe 'on the profile' do
    it 'shows education, courses, languages and children when filled in' do
      dentist.update!(education: "КазНМУ, стоматология, 2012\n\nОрдинатура, 2014", qualifications: 'Эндодонтия, 2021',
                      languages: %w[en ru], accepts_children: true)

      get "/dentist/#{dentist.id}"

      expect(response.body).to include('Образование', 'КазНМУ, стоматология, 2012', 'Ординатура, 2014')
      expect(response.body).to include('Сертификаты и курсы', 'Эндодонтия, 2021')
      expect(response.body).to include('Русский · Английский', 'Принимает детей')
    end

    it 'says nothing about what was not filled in' do
      get "/dentist/#{dentist.id}"

      expect(response.body).not_to include('Образование', 'Сертификаты и курсы', 'Принимает детей', 'Языки приёма')
    end

    it 'lists the prices of the clinics the dentist works at, the visit first' do
      service = Service.create!(name: 'Лечение кариеса', category: 'Терапия')
      dentist.specializations << Specialization.create!(name: 'Терапевт')
      ClinicService.create!(clinic:, service:, price_from: 15_000, price_to: 25_000)

      get "/dentist/#{dentist.id}"

      table = response.parsed_body.at_css('#dentist-prices').parent.text.squish
      expect(table).to include('Приём (консультация) 7 000 ₸', 'Лечение кариеса 15 000 ₸ — 25 000 ₸')
      expect(table.index('Приём')).to be < table.index('Лечение кариеса')
    end
  end

  it 'counts a dentist who sees children under «Детский приём»' do
    other = DentistProfile.create!(user: User.create!(first_name: 'Болат', password: 'password123'), status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: other, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    dentist.update!(accepts_children: true)

    get '/dentists/almaty', params: { kids: '1' }

    expect(response.body).to include('Айгуль Сер')
    expect(response.body).not_to include('Болат')
  end

  describe '/account/details' do
    it 'sends a stranger away' do
      get '/account/details'

      expect(response).to redirect_to(root_path)
    end

    it 'sends away someone who is not a dentist' do
      login_as(User.create!(first_name: 'Пациент', password: 'password123'))

      patch '/account/details', params: { dentist_profile: { education: 'x' } }

      expect(response).to redirect_to(root_path)
      expect(dentist.reload.education).to be_nil
    end

    it "saves the dentist's own details, and only theirs" do
      login_as(dentist_user)

      get '/account/details'
      expect(response).to have_http_status(:ok)

      patch '/account/details', params: { dentist_profile: {
        education: 'КазНМУ, 2012', qualifications: 'Курс, 2020', languages: ['', 'kk', 'ru', 'xx'],
        accepts_children: '1', whatsapp: '8 701 222 33 44', status: 'approved', user_id: SecureRandom.uuid
      } }

      expect(response).to redirect_to(account_details_path)
      dentist.reload
      expect(dentist).to have_attributes(education: 'КазНМУ, 2012', qualifications: 'Курс, 2020', accepts_children: true,
                                         whatsapp: '+77012223344', user_id: dentist_user.id)
      expect(dentist.ordered_languages).to eq(%w[ru kk])
    end

    it 'clears the languages when every box is unticked' do
      dentist.update!(languages: %w[ru])
      login_as(dentist_user)

      patch '/account/details', params: { dentist_profile: { languages: [''] } }

      expect(dentist.reload.languages).to eq([])
    end

    it 'shows the error for a number that is not a WhatsApp one and keeps the old one' do
      dentist.update!(whatsapp: '+77012223344')
      login_as(dentist_user)

      patch '/account/details', params: { dentist_profile: { whatsapp: '123' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('казахстанским номером')
      expect(dentist.reload.whatsapp).to eq('+77012223344')
    end
  end
end
