# frozen_string_literal: true

require 'rails_helper'

# The doctor's side of the cabinet on the site (ADR 0002): the profile, the
# answers to clinics, the schedule and days off, the inbox. The same rules as
# the app's mutations, through the same services.
RSpec.describe 'Doctor cabinet', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000310',
                   email: 'doctor-cabinet@example.com', status: :approved)
  end
  let!(:specialization) { Specialization.create!(name: 'Терапевт') }
  let(:doctor_user) { User.create!(first_name: 'Айгерим', last_name: 'Нурланова', telegram_id: 660_101, password: 'password123') }
  let(:dentist) do
    DentistProfile.create!(user: doctor_user, status: :approved, bio: 'Лечу каналы', years_of_experience: 7).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end
  let(:patient) { User.create!(first_name: 'Ерлан', last_name: 'Пациентов', telegram_id: 660_102, password: 'password123') }

  def book(at: 3.days.from_now.change(hour: 11), status: :pending, dentist_profile: dentist)
    Appointment.create!(dentist_profile:, clinic:, patient:, requested_at: at, status:)
  end

  describe 'the doctor profile' do
    # From «Врачам и клиникам»: signing in reloads the page, so the doctor
    # comes back to the form rather than to the profile.
    it 'asks a stranger to sign in on the page itself' do
      get '/account/doctor'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-island="sign-in-button"')
    end

    it 'lets a patient become a doctor: the profile waits for moderation' do
      login_as(patient)

      get '/account/doctor'
      expect(response.body).to include('Создать профиль', 'Терапевт')

      patch '/account/doctor', params: { dentist_profile: { years_of_experience: '5', bio: 'Детский врач',
                                                            specialization_ids: ['', specialization.id] } }

      # The next step of a new doctor: what they do.
      expect(response).to redirect_to('/account/procedures')
      profile = patient.reload.dentist_profile
      expect(profile).to be_pending
      expect(profile.years_of_experience).to eq(5)
      expect(profile.specializations).to eq([specialization])
    end

    it 'shows what is wrong and keeps what was typed' do
      login_as(doctor_user)
      dentist

      patch '/account/doctor', params: { dentist_profile: { years_of_experience: '-3', bio: 'Новый текст' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Стаж — целое число лет', 'Новый текст')
      expect(dentist.reload.years_of_experience).to eq(7)
    end

    it 'answers an invitation from a clinic, and only the invited doctor can' do
      other = Clinic.create!(name: 'Dental Lux', city: 'Алматы', address: 'Достык 5', phone: '+77030000311',
                             email: 'lux@example.com', status: :approved)
      invite = ClinicMembership.create!(clinic: other, dentist_profile: dentist, status: :pending_dentist,
                                        confirmed_by_clinic_at: Time.current)

      login_as(patient)
      patch "/account/memberships/#{invite.id}", params: { approve: '1' }
      expect(invite.reload).to be_pending_dentist

      login_as(doctor_user)
      get '/kk/account/doctor'
      expect(response.body).to include('Dental Lux', 'Сізді командаға шақырады')

      patch "/account/memberships/#{invite.id}", params: { approve: '1' }
      expect(invite.reload).to be_active
    end
  end

  describe 'the schedule' do
    before do
      WorkSchedule.create!(clinic_membership: dentist.clinic_memberships.first, weekday: 1, starts_at: '09:00', ends_at: '13:00')
      login_as(doctor_user)
    end

    it "shows the clinic's hours as a week" do
      get '/account/schedule'

      table = response.parsed_body.at_css('table')
      expect(table.text).to include('Smile City', '09:00–13:00', 'Пн')
    end

    it 'marks days off and takes them back' do
      post '/account/days_off',
           params: { day_off: { starts_on: 2.days.from_now.to_date.iso8601, ends_on: 4.days.from_now.to_date.iso8601 } }

      expect(response).to redirect_to('/account/schedule')
      day_off = dentist.days_off.sole
      expect(day_off.dates).to eq(2.days.from_now.to_date..4.days.from_now.to_date)

      delete "/account/days_off/#{day_off.id}"
      expect(dentist.days_off.count).to eq(0)
    end

    it 'refuses dates in the past, as the app does' do
      post '/account/days_off', params: { day_off: { starts_on: 5.days.ago.to_date.iso8601, ends_on: 3.days.ago.to_date.iso8601 } }

      follow_redirect!
      expect(response.body).to include('Эти даты уже прошли')
      expect(dentist.days_off.count).to eq(0)
    end
  end

  describe 'the inbox' do
    it 'is only for a dentist or a clinic admin' do
      login_as(patient)
      get '/account/inbox'
      expect(response).to redirect_to('/account')
    end

    it "lists the doctor's requests, pending first, and listens for new ones" do
      book(at: 5.days.from_now.change(hour: 10), status: :confirmed)
      book(at: 6.days.from_now.change(hour: 10))
      login_as(doctor_user)

      get '/account/inbox'

      rows = response.parsed_body.css('table tbody tr')
      expect(rows.size).to eq(2)
      expect(rows.first.text).to include('Ерлан Пациентов', 'Ждёт ответа', 'Подтвердить')
      expect(response.body).to include('<turbo-cable-stream-source', 'name="turbo-refresh-method" content="morph"')
    end

    it "shows a clinic admin every dentist's requests, with a filter by dentist" do
      admin = User.create!(first_name: 'Админ', telegram_id: 660_103, password: 'password123')
      ClinicAdmin.create!(clinic:, user: admin, invited_by: admin, status: :active, invited_at: Time.current, accepted_at: Time.current)
      colleague = DentistProfile.create!(user: User.create!(first_name: 'Динара', telegram_id: 660_104, password: 'password123'),
                                         status: :approved)
      ClinicMembership.create!(clinic:, dentist_profile: colleague, status: :active)
      book
      book(dentist_profile: colleague)
      login_as(admin)

      get '/account/inbox'
      expect(response.parsed_body.css('table tbody tr').size).to eq(2)

      get "/account/inbox?dentist=#{colleague.id}"
      expect(response.parsed_body.css('table tbody tr').size).to eq(1)
      expect(response.parsed_body.at_css('table tbody').text).to include('Динара')
    end

    it 'never shows somebody else’s request' do
      other_doctor = DentistProfile.create!(user: User.create!(first_name: 'Чужой', telegram_id: 660_105, password: 'password123'),
                                            status: :approved)
      ClinicMembership.create!(clinic:, dentist_profile: other_doctor, status: :active)
      foreign = book(dentist_profile: other_doctor)
      dentist
      login_as(doctor_user)

      get "/account/inbox/#{foreign.id}"
      expect(response).to redirect_to('/account/inbox')

      patch "/account/inbox/#{foreign.id}", params: { status: 'confirmed' }
      expect(foreign.reload).to be_pending
    end

    it 'confirms a request, then marks the visit done; the patient side refreshes' do
      request = book
      login_as(doctor_user)

      get "/account/inbox/#{request.id}"
      expect(response.body).to include('Ерлан Пациентов', 'Smile City', 'Подтвердить', 'Отклонить')

      expect do
        patch "/account/inbox/#{request.id}", params: { status: 'confirmed' }
      end.to have_broadcasted_to(Turbo::StreamsChannel.send(:stream_name_from, [patient, :visits]))
      expect(request.reload).to be_confirmed
      follow_redirect!
      expect(response.body).to include('Заявка подтверждена')

      travel_to(request.requested_at + 1.hour) do
        login_as(doctor_user)
        patch "/account/inbox/#{request.id}", params: { status: 'completed' }
      end
      expect(request.reload).to be_completed
    end

    it 'refuses a status the request cannot move to' do
      request = book
      login_as(doctor_user)

      patch "/account/inbox/#{request.id}", params: { status: 'completed' }

      expect(request.reload).to be_pending
      follow_redirect!
      expect(response.body).to include(I18n.t('inbox.already_handled'))
    end

    it 'tells an open inbox about a new request' do
      dentist

      expect { book }.to have_broadcasted_to(Turbo::StreamsChannel.send(:stream_name_from, [clinic, :requests]))
    end
  end
end
