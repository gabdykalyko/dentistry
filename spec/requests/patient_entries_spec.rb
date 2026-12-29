# frozen_string_literal: true

require 'rails_helper'

# The clinic writes a patient in by hand. Off unless the server may hold real
# people's data; on the test site for demo clinics only; and no clinic ever
# learns from it who another clinic's patients are.
RSpec.describe 'Writing a patient in by hand', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { person('Гульнара') }
  let(:stranger) { person('Чужой') }
  let(:doctor_user) { person('Ерлан') }
  let(:online_patient) { person('Айгерим') }
  let!(:clinic) { clinic_of('Smile', owner) }
  let!(:other_clinic) { clinic_of('Dent', stranger) }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved, procedures_confirmed_at: Time.current) }
  let!(:membership) { join(clinic) }
  let(:monday) { (Date.current + 7).next_occurring(:monday) }
  let(:enabled) { true }
  let(:demo_site) { false }

  before do
    allow(Rails.configuration.x).to receive_messages(patient_entry: enabled, demo_data: demo_site)
    login_as(owner)
  end

  def person(first_name) = User.create!(first_name:, last_name: 'Тестов', telegram_id: rand(10**9), password: 'password123')

  def clinic_of(name, owner, **)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: "#{name.downcase}@example.com",
                   status: :approved, **).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end

  def join(clinic)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active).tap do |record|
      record.work_schedules.create!(weekday: 1, starts_at: '10:00', ends_at: '14:00')
    end
  end

  def at(time, date = monday) = Time.zone.parse("#{date} #{time}")

  def enter(time: '11:00', clinic: self.clinic, name: 'Камила Звонкова', phone: '8 701 123 45 67', **)
    post "/account/calendar/#{clinic.id}/visits",
         params: { at: "#{monday}T#{time}", for: profile.id, guest_name: name, guest_phone: phone, minutes: 60, ** }
  end

  def known(phone, clinic: self.clinic)
    post "/account/calendar/#{clinic.id}/known-patients", params: { guest_phone: phone }
    response.parsed_body.text.squish
  end

  def panel(clinic = self.clinic)
    get "/account/calendar/#{clinic.id}?at=#{monday}T11:00&for=#{profile.id}"
    response.parsed_body.at_css('#calendar_panel')
  end

  def free = Appointments::Services::SlotFinder.new(membership.reload).slots_on(monday).map { |time| time.strftime('%H:%M') }

  describe 'a call' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'is confirmed at once and gone from online booking', :aggregate_failures do
      expect { enter }.not_to have_enqueued_job(AppointmentNotificationJob)

      expect(response).to redirect_to("/account/calendar/#{clinic.id}?date=#{monday}")
      expect(Appointment.sole).to have_attributes(status: 'confirmed', guest_name: 'Камила Звонкова', guest_phone: '+77011234567',
                                                  duration_minutes: 60, entered_by: owner, patient: nil, scheduled_at: at('11:00'))
      expect(free).to eq(%w[10:00 10:30 12:00 12:30 13:00 13:30])
    end

    it 'asks for the phone first, and Enter in any field saves', :aggregate_failures do
      form = panel.at_css('form')

      expect(form.css('input[type=tel], input[type=text]').pluck('name')).to eq(%w[guest_phone guest_name])
      expect(form.at_css('[name=guest_phone]')['autofocus']).to be_present
      expect(form.css('input[type=submit]').size).to eq(1)
    end

    it 'keeps the procedure when the doctor does it' do
      service = Service.create!(name: 'Лечение каналов', category: 'therapy')
      profile.dentist_services.create!(service:)
      enter(service_id: service.id)

      expect(Appointment.sole.service).to eq(service)
    end

    it 'may be outside the hours, and earlier today for whoever already came', :aggregate_failures do
      enter(time: '18:00')
      expect(Appointment.count).to eq(1)

      travel_to(at('12:10')) { enter(time: '10:00', name: 'Утренний Гость') }
      expect(Appointment.count).to eq(2)
    end

    it 'comes back with what was typed when something is wrong', :aggregate_failures do
      BusyTime.create!(dentist_profile: profile, clinic:, starts_at: at('11:30'), ends_at: at('12:00'))
      profile.days_off.create!(starts_on: monday + 7, ends_on: monday + 7)
      { { phone: '12345' } => 'guest_phone', { name: ' ' } => 'guest_name', {} => 'taken',
        { at: "#{monday + 7}T11:00" } => 'day_off', { at: "#{Date.current - 1}T11:00" } => nil }.each do |wrong, error|
        enter(**wrong)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(I18n.t("clinic_calendar.entry_errors.#{error}")) if error
      end
      expect(Appointment.count).to eq(0)
    end

    it 'is not told to a patient who has no Telegram here, and the clinic is told so', :aggregate_failures do
      enter
      get "/account/calendar/#{clinic.id}?date=#{monday}&visit=#{Appointment.sole.id}"

      expect(response.body).to include(I18n.t('clinic_calendar.entered_by_clinic'), '+77011234567')
      expect(response.body).to include(I18n.t('inbox.confirm_silent.cancelled'))
    end
  end

  describe 'somebody at the desk right now' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'is offered the current half hour first', :aggregate_failures do
      travel_to(at('12:10')) do
        get "/account/calendar/#{clinic.id}?new=1"
        expect(response.parsed_body.at_css('#calendar_panel select[name=time] option').text).to eq('12:00, сейчас')

        post "/account/calendar/#{clinic.id}/visits",
             params: { to: monday, time: '12:00', for: profile.id, guest_name: 'Камила', guest_phone: '87011234567', minutes: 30 }
        expect(Appointment.sole.requested_at).to eq(at('12:00'))
      end
    end
  end

  describe 'who is calling' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before do
      join(other_clinic)
      visit = { dentist_profile: profile, clinic:, entered_by: owner, guest_phone: '+77011234567', duration_minutes: 30 }
      Appointment.create!(**visit, guest_name: 'Камила Звонкова', requested_at: at('10:00', monday - 14), status: :completed)
      Appointment.create!(**visit, guest_name: 'камила звонкова', requested_at: at('10:00', monday - 21), status: :no_show)
      Appointment.create!(**visit, guest_name: 'Сын Камилы', requested_at: at('11:00', monday - 21), status: :completed)
      Appointment.create!(**visit, clinic: other_clinic, entered_by: stranger, guest_name: 'Тайный Пациент', requested_at: at('13:00'),
                                   status: :confirmed)
    end

    it 'finds this clinic’s people by the whole number, however it is typed', :aggregate_failures do
      ['8 701 123 45 67', '+7 (701) 123-45-67', '7011234567'].each do |phone|
        expect(known(phone)).to include('Камила Звонкова', '1 визит', 'не пришёл 1 раз', 'Сын Камилы')
      end
      expect(response.parsed_body.css('[data-known-patient]').size).to eq(2)
    end

    it 'never says anything of another clinic’s, nor of a part of a number', :aggregate_failures do
      expect(known('8 701 123 45 67')).not_to include('Тайный')
      expect(known('701 123')).to be_empty
      expect(known('%')).to be_empty

      login_as(stranger)
      expect(known('8 701 123 45 67', clinic: other_clinic)).to include('Тайный Пациент')
      expect(response.body).not_to include('Камила')
      expect(known('8 701 123 45 67', clinic:)).not_to include('Камила')
    end

    it 'shows the other clinic’s patient as time only', :aggregate_failures do
      get "/account/calendar/#{clinic.id}?date=#{monday}"

      expect(response.body).to include('Занят в другом месте')
      expect(response.body).not_to include('Тайный')
    end
  end

  describe 'who may' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'is the clinic’s owner and admins, not its doctor, a patient or another clinic', :aggregate_failures do
      [doctor_user, online_patient, stranger].each do |user|
        login_as(user)
        enter
        known('8 701 123 45 67')
        expect(response).not_to have_http_status(:ok)
      end
      login_as(doctor_user)
      get "/account/my-day?at=#{monday}T11:00"
      expect(response.parsed_body.at_css('[name=guest_phone]')).to be_nil
      expect(Appointment.count).to eq(0)

      login_as(person('Админ').tap { |user| ClinicAdmin.create!(clinic:, user:, status: :active, role: :admin) })
      enter
      expect(Appointment.count).to eq(1)
    end
  end

  context 'when the server is not where the data may be' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:enabled) { false }

    it 'is off, says why, and leaves «занято»', :aggregate_failures do
      expect(panel.text).to include(I18n.t('clinic_calendar.entry_off'), I18n.t('clinic_calendar.close_time'))
      expect(panel.at_css('[name=guest_phone], [name=guest_name]')).to be_nil

      enter
      expect(response).to have_http_status(:forbidden)
      known('8 701 123 45 67')
      expect(response).to have_http_status(:forbidden)
      expect(Appointment.count).to eq(0)
    end
  end

  context 'when it is the test site' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:demo_site) { true }

    it 'is off for a real clinic', :aggregate_failures do
      expect(panel.text).to include(I18n.t('clinic_calendar.entry_demo_only'))
      enter
      expect(Appointment.count).to eq(0)
    end

    it 'works for a demo clinic, with a warning on the form', :aggregate_failures do
      demo = clinic_of('Demo', owner, id: DemoRecord.id(:clinic, 1))
      join(demo)
      expect(panel(demo).text).to include(I18n.t('clinic_calendar.entry_demo'))
      enter(clinic: demo)
      expect(Appointment.sole.clinic).to eq(demo)
    end
  end

  it 'keeps names and phones out of the log, of errors and of push texts', :aggregate_failures do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    expect(filter.filter('guest_name' => 'Камила', 'guest_phone' => '8701').values).to all(eq('[FILTERED]'))

    log = StringIO.new
    allow(ActionController::Base).to receive(:logger).and_return(ActiveSupport::Logger.new(log))
    enter
    known('8 701 123 45 67')
    expect(log.string).to include('PatientEntriesController')
    expect(log.string).not_to match(/Звонкова|7011234567|701 123/)
    expect(Appointment.sole.inspect).not_to match(/Звонкова|7011234567/)

    expect { Appointment.sole.update!(status: :cancelled) }.not_to have_enqueued_job(PushNotificationJob)
  end
end
