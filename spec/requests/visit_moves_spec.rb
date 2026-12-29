# frozen_string_literal: true

require 'rails_helper'

# The clinic moves a visit and marks one nobody came to. The patient hears of a
# move once, with both times, and of a no-show not at all.
RSpec.describe 'Moving a visit and no-shows', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  include ActiveJob::TestHelper

  let(:owner) { person('Гульнара') }
  let(:stranger) { person('Чужой') }
  let(:doctor_user) { person('Ерлан') }
  let(:patient) { person('Айгерим') }
  let(:other_patient) { person('Мадина') }
  let!(:clinic) { clinic_of('Smile', owner) }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved) }
  let(:monday) { (Date.current + 7).next_occurring(:monday) }
  let!(:membership) do
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active).tap do |record|
      record.work_schedules.create!(weekday: 1, starts_at: '10:00', ends_at: '14:00')
    end
  end
  let!(:visit) { book('10:00') }

  def person(first_name) = User.create!(first_name:, last_name: 'Тестов', telegram_id: rand(10**9), password: 'password123')

  def clinic_of(name, owner)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: "#{name.downcase}@example.com",
                   status: :approved).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end

  def at(time, date = monday) = Time.zone.parse("#{date} #{time}")
  def book(time, patient: self.patient, **) = Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: at(time), **)

  def move(time, to: monday, minutes: 30, clinic: self.clinic, visit: self.visit)
    patch "/account/calendar/#{clinic.id}/visits/#{visit.id}", params: { to:, time:, minutes: }
  end

  def messages
    perform_enqueued_jobs(only: AppointmentNotificationJob)
    sent = enqueued_jobs.select { |job| job['job_class'] == 'TelegramMessageJob' }
    sent.map { |job| job['arguments'].first.slice('chat_id', 'text').values }
  end

  describe 'moving' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before do
      clear_enqueued_jobs
      login_as(owner)
    end

    it 'changes the time, answers the request and frees the old half hour', :aggregate_failures do
      move('12:30')

      expect(response).to redirect_to("/account/calendar/#{clinic.id}?date=#{monday}")
      expect(visit.reload).to have_attributes(status: 'confirmed', requested_at: at('12:30'), scheduled_at: at('12:30'))
      expect(book('10:00', patient: other_patient)).to be_persisted
    end

    it 'tells the patient once, with both times, and the doctor', :aggregate_failures do
      move('12:30')
      sent = messages

      expect(sent.map(&:first)).to contain_exactly(patient.telegram_id, doctor_user.telegram_id)
      expect(sent.to_h[patient.telegram_id]).to include('перенесла', '10:00', '12:30')
    end

    it 'changes only the length without a word to anybody', :aggregate_failures do
      move('10:00', minutes: 90)

      expect(visit.reload).to have_attributes(status: 'pending', duration_minutes: 90)
      expect(messages).to be_empty
    end

    it 'may go outside the hours, never onto taken time, a day off or the past', :aggregate_failures do
      move('19:00')
      expect(visit.reload.requested_at).to eq(at('19:00'))

      book('12:00', patient: other_patient)
      BusyTime.create!(dentist_profile: profile, clinic:, starts_at: at('13:00'), ends_at: at('13:30'))
      profile.days_off.create!(clinic:, starts_on: monday + 1, ends_on: monday + 1)
      [['12:00', monday], ['11:30', monday, 60], ['13:00', monday], ['10:00', monday + 1], ['10:00', Date.current - 1],
       ['', monday]].each do |time, to, minutes|
        move(time, to:, minutes: minutes || 30)
        expect(response).to have_http_status(:unprocessable_content)
      end
      expect(visit.reload.requested_at).to eq(at('19:00'))
    end

    it 'reminds again before the new time, but not right after the message about it', :aggregate_failures do
      visit.update!(status: :confirmed, reminded_at: Time.current)
      move('12:30')
      expect(visit.reload.reminded_at).to be_nil

      travel_to(at('10:00')) { move('13:30') }
      expect(visit.reload.reminded_at).to be_present
    end

    it 'offers the day’s free times, its own among them, and the rest apart', :aggregate_failures do
      book('11:00', patient: other_patient)
      get "/account/calendar/#{clinic.id}?date=#{monday}&visit=#{visit.id}&move=1"
      groups = response.parsed_body.css('select[name=time] optgroup').to_h { |group| [group['label'], group.css('option').map(&:text)] }

      expect(groups['В часы приёма']).to eq(%w[10:00 10:30 11:30 12:00 12:30 13:00 13:30])
      expect(groups['Вне часов приёма']).to include('09:30', '14:00', '19:00')
    end

    it 'is not for a visit already closed', :aggregate_failures do
      visit.update!(status: :cancelled)
      move('12:30')

      expect(response.body).to include(I18n.t('clinic_calendar.move_errors.closed'))
      expect(visit.reload).to be_cancelled
    end
  end

  it 'is the clinic’s and the doctor’s, nobody else’s', :aggregate_failures do
    other_clinic = clinic_of('Dent', stranger)
    login_as(stranger)
    move('12:30')
    move('12:30', clinic: other_clinic)
    login_as(patient)
    patch "/account/my-day/visits/#{visit.id}", params: { to: monday, time: '12:30', minutes: 30 }
    expect(visit.reload.requested_at).to eq(at('10:00'))

    login_as(doctor_user)
    patch "/account/my-day/visits/#{visit.id}", params: { to: monday, time: '12:30', minutes: 30 }
    expect(visit.reload.requested_at).to eq(at('12:30'))
  end

  describe 'nobody came' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    def answer(status) = patch("/account/inbox/#{visit.id}", params: { status: })

    before do
      visit.update!(status: :confirmed)
      clear_enqueued_jobs
      login_as(owner)
    end

    it 'can be said only once the time has come', :aggregate_failures do
      answer('no_show')
      expect(visit.reload).to be_confirmed

      travel_to(at('10:05')) { answer('no_show') }
      expect(visit.reload).to be_no_show
      expect(messages).to be_empty
    end

    it 'gives no review, frees the time and can turn into a visit after all', :aggregate_failures do
      travel_to(at('10:05')) do
        answer('no_show')
        expect(Appointments::Services::SlotFinder.new(membership).slots_on(monday)).to include(at('10:30'))
        get "/account/calendar/#{clinic.id}"
        expect(response.parsed_body.at_css('[data-calendar-grid]').text).to include('Айгерим')

        login_as(patient)
        get "/appointments/#{visit.id}/review/new"
        expect(response).not_to have_http_status(:ok)
        get '/visits'
        expect(response.body).to include('Приём не состоялся')

        login_as(owner)
        answer('completed')
      end
      expect(visit.reload).to be_completed
    end
  end
end
