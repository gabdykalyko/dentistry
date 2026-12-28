# frozen_string_literal: true

require 'rails_helper'

# A dentist is one person: what the site promises a patient has to hold across
# clinics, hours, days off and two people pressing buttons at once.
RSpec.describe 'Booking integrity', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { User.create!(first_name: 'Гульнара', telegram_id: 672_001, password: 'password123') }
  let(:doctor_user) { User.create!(first_name: 'Ерлан', last_name: 'Врачев', telegram_id: 672_002, password: 'password123') }
  let(:patient) { User.create!(first_name: 'Айгерим', telegram_id: 672_003, password: 'password123') }
  let(:other_patient) { User.create!(first_name: 'Мадина', telegram_id: 672_004, password: 'password123') }
  let!(:clinic) { clinic_of('Smile') }
  let!(:other_clinic) { clinic_of('Dent') }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved) }
  let!(:membership) { join(clinic) }
  let!(:other_membership) { join(other_clinic) }
  # A Monday at least a week ahead.
  let(:monday) { (Date.current + 7).next_occurring(:monday) }

  def clinic_of(name)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412',
                   email: "#{name.downcase}@example.com", status: :approved).tap do |record|
      ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner)
    end
  end

  def join(clinic)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active)
  end

  def works(membership, from: '09:00', to: '18:00')
    WorkSchedule.create!(clinic_membership: membership, weekday: 1, starts_at: from, ends_at: to)
  end

  def opens(clinic, weekday: 1, from: '09:00', to: '19:00')
    OpeningHour.create!(clinic:, weekday:, opens_at: from, closes_at: to)
  end

  def at(time)
    Time.zone.parse("#{monday} #{time}")
  end

  def book(time, clinic: self.clinic, patient: self.patient, **attributes)
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: at(time), **attributes)
  end

  def free(membership, date = monday)
    Appointments::Services::SlotFinder.new(membership.reload).slots_on(date).map { |time| time.strftime('%H:%M') }
  end

  def week(*stretches, weekday: 1)
    { weekday.to_s => stretches.each_with_index.to_h { |(from, to), index| [index.to_s, { from:, to: }] } }
  end

  describe 'one dentist, two clinics' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { [membership, other_membership].each { |record| works(record) } }

    it 'takes the half hour away in the other clinic, on the card too', :aggregate_failures do
      book('10:00')

      expect(free(other_membership)).not_to include('10:00')
      board = Appointments::Services::SlotBoard.new([other_membership.reload], dates: [monday])
      expect(board.slots_for(other_membership)[monday]).not_to include(at('10:00'))
    end

    it 'refuses the request there with the usual “just taken” answer' do
      book('10:00')
      login_as(other_patient)
      input = { dentistProfileId: profile.id, clinicId: other_clinic.id, requestedAt: at('10:00').iso8601 }
      body = graphql_request(query: <<~GRAPHQL, variables: { input: })
        mutation($input: CreateAppointmentRequestInput!) { createAppointmentRequest(input: $input) { errors { code } } }
      GRAPHQL

      expect(body.dig('data', 'createAppointmentRequest', 'errors')).to eq([{ 'code' => 'SLOT_UNAVAILABLE' }])
    end

    it 'is held by the database, overlaps and not only equal times', :aggregate_failures do
      book('10:00')
      late = Appointment.new(patient: other_patient, dentist_profile: profile, clinic: other_clinic, requested_at: at('10:15'))

      expect { late.save!(validate: false) }.to raise_error(ActiveRecord::StatementInvalid, /appointments_dentist_time_free/)
      expect(book('10:30', clinic: other_clinic, patient: other_patient)).to be_persisted
    end

    it 'frees the time again when the first request is called off' do
      book('10:00').update!(status: :cancelled)

      expect(book('10:00', clinic: other_clinic, patient: other_patient)).to be_persisted
    end
  end

  describe 'a dentist whose hours the clinic has not set' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { opens(clinic) }

    it 'is booked into the clinic’s hours and not on its closed days', :aggregate_failures do
      expect(free(membership)).to include('09:00', '18:30')
      expect(free(membership)).not_to include('19:00')
      expect(free(membership, monday + 6)).to be_empty

      sunday = Appointment.new(patient:, dentist_profile: profile, clinic:, requested_at: Time.zone.parse("#{monday + 6} 20:00"))
      expect(sunday).not_to be_valid
    end

    it 'shows the owner what to do about it' do
      login_as(owner)
      get "/account/clinics/#{clinic.id}"

      expect(response.body).to include(I18n.t('hours.doctor_by_clinic'))
    end

    it 'says in the app that the times come from a schedule' do
      body = graphql_request(query: "{ dentistDetail(id: \"#{profile.id}\") { clinics { id hasSchedule } } }")

      expect(body.dig('data', 'dentistDetail', 'clinics')).to include('id' => clinic.id, 'hasSchedule' => true)
    end

    it 'lists the bookings left outside when the clinic changes the doctor’s week back to empty' do
      works(membership, from: '19:00', to: '21:00')
      book('20:00')
      login_as(owner)
      patch "/account/clinics/#{clinic.id}/doctors/#{membership.id}/hours", params: { week: week(['', '']) }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('hours.save_anyway'))
    end
  end

  describe 'until midnight' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:hours_path) { "/account/clinics/#{clinic.id}/doctors/#{membership.id}/hours" }

    before { login_as(owner) }

    it 'can be set for a doctor, and the last half hour is offered', :aggregate_failures do
      patch hours_path, params: { week: week(['22:00', '00:00']) }

      expect(response).to have_http_status(:see_other)
      expect(free(membership)).to eq(%w[22:00 22:30 23:00 23:30])

      get "/account/clinics/#{clinic.id}"
      expect(response.body).to include('22:00–00:00')

      get hours_path
      expect(response.body).to include('value="00:00"')
      expect(response.body).not_to include('value="23:59"')
    end

    it 'is carried into a doctor’s form from the clinic’s hours' do
      opens(clinic, weekday: 6, from: '10:00', to: '23:59')
      get hours_path

      expect(response.body).to include('name="week[6][0][from]" value="10:00"')
      expect(response.body).to include('name="week[6][0][to]" value="00:00"')
    end

    it 'never drops a day whose clinic hours are off the half hour: rounds inward and says so', :aggregate_failures do
      opens(clinic, weekday: 2, from: '09:15', to: '18:45')
      get hours_path

      expect(response.body).to include('name="week[2][0][from]" value="09:30"')
      expect(response.body).to include('name="week[2][0][to]" value="18:30"')
      expect(response.body).to include(I18n.t('hours.rounded', days: I18n.t('date.day_names')[2].downcase))
    end
  end

  describe 'two people editing the same hours' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:hours_path) { "/account/clinics/#{clinic.id}/doctors/#{membership.id}/hours" }

    before do
      works(membership)
      login_as(owner)
    end

    def version
      get hours_path
      response.parsed_body.at('input[name="version"]')['value']
    end

    it 'does not let an old form wipe what was saved meanwhile', :aggregate_failures do
      stale = version
      patch hours_path, params: { version: stale, week: week(%w[09:00 18:00]).merge(week(%w[10:00 14:00], weekday: 6)) }
      patch hours_path, params: { version: stale, week: week(%w[11:00 18:00]) }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('hours.stale'), 'value="11:00"')
      expect(membership.work_schedules.reload.map(&:weekday)).to contain_exactly(1, 6)

      # Having seen it, they may save theirs.
      fresh = response.parsed_body.at('input[name="version"]')['value']
      patch hours_path, params: { version: fresh, week: week(%w[11:00 18:00]) }
      expect(response).to have_http_status(:see_other)
    end

    it 'keeps the old version through «Вт–пт как понедельник»' do
      stale = version
      WorkSchedule.create!(clinic_membership: membership, weekday: 6, starts_at: '10:00', ends_at: '14:00')
      patch hours_path, params: { version: stale, copy_monday: '1', week: week(%w[09:00 18:00]) }

      expect(response.parsed_body.at('input[name="version"]')['value']).to eq(stale)
    end
  end

  describe 'a day off over booked patients' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let!(:appointment) do
      works(membership)
      book('10:00')
    end
    let(:add) do
      <<~GRAPHQL
        mutation($input: AddDayOffInput!) {
          addDayOff(input: $input) { dayOff { id } affected { id } errors { code } }
        }
      GRAPHQL
    end

    before { login_as(doctor_user) }

    it 'lists them and asks first; confirmed, it keeps the requests', :aggregate_failures do
      post '/account/days_off', params: { day_off: { starts_on: monday.iso8601 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Айгерим', I18n.t('schedule.add_anyway'))
      expect(profile.days_off).to be_empty

      confirm = response.parsed_body.at('input[name="confirm"]')['value']
      post '/account/days_off', params: { day_off: { starts_on: monday.iso8601 }, confirm: }

      expect(profile.days_off.count).to eq(1)
      expect(appointment.reload).to be_pending
    end

    it 'asks the same of the app', :aggregate_failures do
      input = { startsOn: monday.iso8601, endsOn: monday.iso8601 }
      body = graphql_request(query: add, variables: { input: })

      expect(body.dig('data', 'addDayOff')).to include('dayOff' => nil, 'affected' => [{ 'id' => appointment.id }],
                                                       'errors' => [{ 'code' => 'DAY_OFF_HAS_APPOINTMENTS' }])

      body = graphql_request(query: add, variables: { input: input.merge(keepAppointments: true) })
      expect(body.dig('data', 'addDayOff', 'dayOff', 'id')).to be_present
    end
  end

  describe 'two answers to one request at the same moment' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let!(:appointment) { book('10:00') }

    def answer(user, record, status)
      Appointments::Services::StatusChange.new(user:, appointment: record, status:, source: 'web').call
    end

    it 'tells the patient once when two admins confirm' do
      first = Appointment.find(appointment.id)
      second = Appointment.find(appointment.id)

      expect do
        expect(answer(owner, first, 'confirmed')).to be_success
        expect(answer(owner, second, 'confirmed')).not_to be_success
      end.to have_enqueued_job(AppointmentNotificationJob).with(appointment_id: appointment.id, audience: 'patient').once
    end

    it 'does not confirm what the patient has just called off', :aggregate_failures do
      clinic_copy = Appointment.find(appointment.id)

      expect(answer(patient, Appointment.find(appointment.id), 'cancelled')).to be_success
      expect(answer(owner, clinic_copy, 'confirmed').error_code).to eq('INVALID_APPOINTMENT_STATUS_TRANSITION')
      expect(appointment.reload).to be_cancelled
    end

    it 'lets the patient’s cancellation stand when it arrives just after the confirmation', :aggregate_failures do
      patient_copy = Appointment.find(appointment.id)

      expect(answer(owner, Appointment.find(appointment.id), 'confirmed')).to be_success
      expect(answer(patient, patient_copy, 'cancelled')).to be_success
      expect(appointment.reload).to be_cancelled
      expect(appointment.scheduled_at).to be_present
    end
  end
end
