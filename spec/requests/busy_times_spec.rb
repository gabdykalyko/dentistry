# frozen_string_literal: true

require 'rails_helper'

# «Занято», one-off breaks and a day the clinic closes for its doctor: patients
# are offered none of that time, and another clinic learns only what it must.
RSpec.describe 'Busy times and closed days', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { person('Гульнара') }
  let(:stranger) { person('Чужой') }
  let(:doctor_user) { person('Ерлан') }
  let(:patient) { person('Айгерим') }
  let!(:clinic) { clinic_of('Smile', owner) }
  let!(:other_clinic) { clinic_of('Dent', stranger) }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved) }
  let!(:membership) { join(clinic) }
  let(:monday) { (Date.current + 7).next_occurring(:monday) }

  def person(first_name) = User.create!(first_name:, last_name: 'Тестов', telegram_id: rand(10**9), password: 'password123')

  def clinic_of(name, owner)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: "#{name.downcase}@example.com",
                   status: :approved).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end

  def join(clinic)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active).tap do |record|
      record.work_schedules.create!(weekday: 1, starts_at: '10:00', ends_at: '14:00')
    end
  end

  def at(time) = Time.zone.parse("#{monday} #{time}")

  def book(time, clinic: self.clinic)
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: at(time))
  end

  def take(time, minutes: 60, clinic: self.clinic, **)
    post "/account/calendar/#{clinic.id}/busy", params: { at: "#{monday}T#{time}", for: profile.id, minutes:, ** }
  end

  def free(membership = self.membership)
    slots = Appointments::Services::SlotFinder.new(membership.reload).slots_on(monday)
    board = Appointments::Services::SlotBoard.new([membership], dates: [monday]).slots_for(membership)[monday] || []
    expect(board).to eq(slots)
    slots.map { |time| time.strftime('%H:%M') }
  end

  describe 'taking time' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { login_as(owner) }

    it 'takes it away from patients at once, in the list and on the profile', :aggregate_failures do
      take('11:00', minutes: 90)

      expect(response).to redirect_to("/account/calendar/#{clinic.id}?date=#{monday}")
      expect(free).to eq(%w[10:00 10:30 12:30 13:00 13:30])
      expect(Appointment.new(patient:, dentist_profile: profile, clinic:, requested_at: at('11:30'))).not_to be_valid
    end

    it 'has nowhere to write a name or a note: columns, form and request', :aggregate_failures do
      expect(BusyTime.column_names).to match_array(%w[id dentist_profile_id clinic_id kind starts_at ends_at created_at updated_at])

      get "/account/calendar/#{clinic.id}?at=#{monday}T11:00&for=#{profile.id}"
      form = response.parsed_body.at_css('#calendar_panel form')
      expect(form.css('input:not([type=hidden]):not([type=radio]):not([type=submit]), textarea')).to be_empty
    end

    it 'does not go over a visit, and says so', :aggregate_failures do
      book('11:30')
      take('11:00')

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('clinic_calendar.taken'))
      expect(BusyTime.count).to eq(0)
    end

    it 'does not go over another «занято», even past the check in the model', :aggregate_failures do
      take('11:00')
      take('11:30')
      expect(BusyTime.count).to eq(1)

      raw = BusyTime.first.attributes.merge('id' => SecureRandom.uuid, 'starts_at' => at('11:30'))
      insert = -> { BusyTime.insert!(raw) } # rubocop:disable Rails/SkipsModelValidations -- the database is what is tested
      expect(&insert).to raise_error(ActiveRecord::ExclusionViolation)
    end

    it 'is freed with a click', :aggregate_failures do
      take('11:00', kind: 'break')
      get "/account/calendar/#{clinic.id}?busy=#{BusyTime.first.id}&date=#{monday}"
      expect(response.parsed_body.at_css('#calendar_panel').text).to include('Перерыв', 'Освободить время')

      delete "/account/calendar/#{clinic.id}/busy/#{BusyTime.first.id}"
      expect(BusyTime.count).to eq(0)
    end

    it 'frees what the doctor took too, when this is their only clinic' do
      own = BusyTime.create!(dentist_profile: profile, starts_at: at('11:00'), ends_at: at('12:00'))
      delete "/account/calendar/#{clinic.id}/busy/#{own.id}"

      expect(BusyTime.exists?(own.id)).to be(false)
    end

    it 'cannot be put for a doctor of another clinic, or in a clinic one does not run', :aggregate_failures do
      other = DentistProfile.create!(user: person('Мадина'), status: :approved)
      post "/account/calendar/#{clinic.id}/busy", params: { at: "#{monday}T11:00", for: other.id, minutes: 30 }
      login_as(stranger)
      take('11:00')

      expect(BusyTime.count).to eq(0)
    end
  end

  describe 'a doctor of two clinics' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let!(:other_membership) { join(other_clinic) }

    it 'is busy in both, and the other clinic sees neither whose it is nor a way to free it', :aggregate_failures do
      login_as(owner)
      take('11:00', kind: 'break')
      busy = BusyTime.first
      expect(free(other_membership)).not_to include('11:00', '11:30')

      login_as(stranger)
      get "/account/calendar/#{other_clinic.id}?date=#{monday}&busy=#{busy.id}"
      expect(response.body).to include('Занят в другом месте')
      expect(response.parsed_body.at_css('[data-calendar-sheet]')).to be_nil

      delete "/account/calendar/#{other_clinic.id}/busy/#{busy.id}"
      expect(BusyTime.exists?(busy.id)).to be(true)
    end

    it 'takes their own time everywhere, and only they give it back', :aggregate_failures do
      login_as(doctor_user)
      post '/account/my-day/busy', params: { at: "#{monday}T11:00", minutes: 60 }
      busy = BusyTime.first
      expect(busy.clinic).to be_nil
      expect(free + free(other_membership)).not_to include('11:00')

      login_as(owner)
      delete "/account/calendar/#{clinic.id}/busy/#{busy.id}"
      expect(BusyTime.exists?(busy.id)).to be(true)

      login_as(doctor_user)
      delete "/account/my-day/busy/#{busy.id}"
      expect(BusyTime.count).to eq(0)
    end

    it 'has a day closed by one clinic only there', :aggregate_failures do
      book('10:00', clinic: other_clinic)
      login_as(owner)
      post "/account/calendar/#{clinic.id}/days-off", params: { for: profile.id, starts_on: monday, ends_on: monday }

      # The other clinic's visit is not this clinic's to know about: nothing was asked.
      expect(response).to have_http_status(:see_other)
      expect(free).to be_empty
      expect(free(other_membership)).to include('11:00')
    end
  end

  describe 'closing a day for a doctor' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:path) { "/account/calendar/#{clinic.id}/days-off" }
    let(:dates) { { for: profile.id, starts_on: monday, ends_on: monday } }

    before { login_as(owner) }

    it 'lists the visits first and closes on the second «yes»', :aggregate_failures do
      visit = book('10:00')
      post path, params: dates
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Айгерим', I18n.t('clinic_calendar.close_day_anyway'))
      expect(DayOff.count).to eq(0)

      post path, params: dates.merge(confirm: response.parsed_body.at('input[name="confirm"]')['value'])
      expect(DayOff.last).to have_attributes(clinic_id: clinic.id, starts_on: monday)
      expect(visit.reload).to be_pending
    end

    it 'is the clinic’s to open again: the doctor sees it and cannot remove it', :aggregate_failures do
      post path, params: dates
      login_as(doctor_user)
      get '/account/schedule'
      expect(response.body).to include('Smile', I18n.t('schedule.closed_by_clinic'))
      delete "/account/days_off/#{DayOff.last.id}"
      expect(DayOff.count).to eq(1)

      login_as(owner)
      delete "#{path}/#{DayOff.last.id}", params: { for: profile.id }
      expect(DayOff.count).to eq(0)
    end

    it 'leaves the doctor’s own day off to the doctor', :aggregate_failures do
      own = profile.days_off.create!(starts_on: monday, ends_on: monday)
      delete "#{path}/#{own.id}", params: { for: profile.id }

      expect(DayOff.exists?(own.id)).to be(true)
      get "/account/calendar/#{clinic.id}?date=#{monday}&doctor=#{profile.id}"
      expect(response.parsed_body.at_css('#calendar_panel').text).to include(I18n.t('clinic_calendar.by_doctor'))
    end
  end

  it 'lets go of the doctor’s time when they leave the clinic' do
    BusyTime.create!(dentist_profile: profile, clinic:, starts_at: at('11:00'), ends_at: at('12:00'))
    profile.days_off.create!(clinic:, starts_on: monday, ends_on: monday)
    membership.destroy!

    expect([BusyTime.count, DayOff.count]).to eq([0, 0])
  end
end
