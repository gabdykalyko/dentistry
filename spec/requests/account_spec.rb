# frozen_string_literal: true

require 'rails_helper'

# «Профиль» on the site (ADR 0002): who is signed in, the way to the doctor's
# and clinic's pages, the documents, signing out and deleting the account —
# what the app's profile tab offers.
RSpec.describe 'Account', type: :request do
  let(:patient) do
    User.create!(first_name: 'Алия', last_name: 'Серик', telegram_id: 880_101, telegram_username: 'aliya', password: 'password123')
  end

  it 'asks a stranger to sign in' do
    get '/account'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-island="sign-in-button"', 'name="robots" content="noindex, nofollow"')
  end

  # The app's profile tab shows a doctor how patients see them; so does this.
  it 'shows a doctor their rating, reviews and published cases, in both languages' do
    clinic = Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000211',
                            email: 'acc-doctor@example.com', status: :approved)
    doctor = User.create!(first_name: 'Айгерим', last_name: 'Врачева', telegram_id: 880_103, password: 'password123')
    dentist = DentistProfile.create!(user: doctor, status: :approved, documents_verified_at: 1.day.ago)
    ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active)
    visit = Appointment.create!(dentist_profile: dentist, clinic:, patient:, requested_at: 3.days.ago, status: :completed)
    Review.create!(author: patient, appointment: visit, reviewable: dentist, rating: 5, body: 'Не больно', tags: %w[painless])
    DentistCase.create!(dentist_profile: dentist, title: 'Виниры', status: :approved)
    login_as(doctor)

    get '/account'
    overview = response.parsed_body.at_css('[aria-labelledby=profile-doctor]').text.squish
    expect(overview).to include('Документы проверены', '5.0 Рейтинг', '1 Отзывы', '1 Работы на сайте', 'Безболезненно 1', 'Не больно')

    get '/kk/account'
    expect(response.body).to include('Пациенттер сізді қалай көреді')

    login_as(patient)
    get '/account'
    expect(response.body).not_to include('Как вас видят пациенты')
  end

  it 'shows a patient who they are, their next visit and the way out' do
    clinic = Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000210',
                            email: 'acc@example.com', status: :approved)
    doctor = User.create!(first_name: 'Врач', last_name: 'Иванов', telegram_id: 880_102, password: 'password123')
    dentist = DentistProfile.create!(user: doctor, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active)
    Appointment.create!(dentist_profile: dentist, clinic:, patient:, requested_at: 2.days.from_now.change(hour: 11), status: :pending)
    login_as(patient)

    get '/account'

    page = response.parsed_body
    expect(page.at_css('h1').text).to include('Алия Серик')
    expect(page.text).to include('@aliya', 'Врач Иванов', 'Smile City', 'Ожидает подтверждения')
    expect(page.at_css("form[action='/users/sign_out']")).to be_present
    expect(page.at_css("a[href='/account/delete']")).to be_present
    # A patient's cabinet is about the patient: no offer to become a doctor
    # or register a clinic (the footer has «Врачам и клиникам»).
    expect(page.text).not_to include('Я врач', 'Зарегистрировать клинику')
  end

  it 'is in Kazakh under /kk' do
    login_as(patient)

    get '/kk/account'

    expect(response.body).to include('Аккаунтты жою', 'Құжаттар', 'href="/kk/visits"')
  end

  it 'offers a dentist their own pages, and the inbox in the tab bar' do
    DentistProfile.create!(user: patient, status: :approved)
    login_as(patient)

    get '/account'

    page = response.parsed_body
    expect(page.text).to include('Клинические случаи', 'Образование и контакты')
    expect(page.css('nav[aria-label="Кабинет"]').last.text).to include('Заявки')
  end

  describe 'deleting the account' do
    it "deletes a patient's account at once and ends the session" do
      login_as(patient)

      get '/account/delete'
      expect(response.body).to include('Будущие записи отменятся')

      delete '/account'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Аккаунт удалён')
      expect(User.exists?(patient.id)).to be(false)
      get '/account'
      expect(response.body).to include('data-island="sign-in-button"')
    end

    it "turns a dentist's into a request for staff" do
      DentistProfile.create!(user: patient, status: :approved)
      login_as(patient)

      get '/account/delete'
      expect(response.body).to include('удаляет поддержка')

      delete '/account'

      expect(response).to redirect_to('/account')
      expect(patient.reload.deletion_requested_at).to be_present
      follow_redirect!
      expect(response.body).to include('Запрос на удаление отправлен')
    end

    it 'needs a session' do
      delete '/account'

      expect(response).to redirect_to('/account')
    end
  end
end
