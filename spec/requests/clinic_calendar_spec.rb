# frozen_string_literal: true

require 'rails_helper'

# The clinic's day: all doctors side by side for the administrator, one
# doctor's own day for the doctor, and nobody else's patients for anybody.
RSpec.describe 'Clinic calendar', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { person('Гульнара', 'Владельцева') }
  let(:stranger) { person('Чужой', 'Админов') }
  let(:doctor_user) { person('Ерлан', 'Врачев') }
  let(:patient) { person('Айгерим', 'Пациентова') }
  let(:other_patient) { person('Секрет', 'Чужаков') }
  let!(:clinic) { clinic_of('Smile', owner) }
  let!(:other_clinic) { clinic_of('Dent', stranger) }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved) }
  let!(:membership) { join(clinic) }
  let(:monday) { (Date.current + 7).next_occurring(:monday) }

  def person(first_name, last_name)
    User.create!(first_name:, last_name:, telegram_id: rand(10**9), password: 'password123')
  end

  def clinic_of(name, owner)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: "#{name.downcase}@example.com",
                   status: :approved).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end

  def join(clinic, dentist_profile: profile)
    ClinicMembership.create!(clinic:, dentist_profile:, status: :active).tap do |record|
      [%w[10:00 13:00], %w[14:00 18:00]].each { |starts_at, ends_at| record.work_schedules.create!(weekday: 1, starts_at:, ends_at:) }
    end
  end

  def book(time, clinic: self.clinic, patient: self.patient, **)
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: Time.zone.parse("#{monday} #{time}"), **)
  end

  def path(clinic = self.clinic, **query) = "/account/calendar/#{clinic.id}?#{{ date: monday.iso8601 }.merge(query).to_query}"
  def page = response.parsed_body
  def grid = page.at_css('[data-calendar-grid]').text.squish

  describe 'the administrator' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { login_as(owner) }

    it 'lands on it from the cabinet: one address leads to their clinic', :aggregate_failures do
      get '/account/calendar'
      expect(response).to redirect_to("/account/calendar/#{clinic.id}")

      get "/account/clinics/#{clinic.id}"
      expect(page.at_css("nav[aria-label='Кабинет'] a[href='/account/calendar']")).to be_present
      expect(page.css('header a').pluck('href')).to include('/account/calendar')
    end

    it 'shows every doctor of the clinic with their hours, and the visits by name', :aggregate_failures do
      colleague = DentistProfile.create!(user: person('Мадина', 'Коллегова'), status: :approved)
      join(clinic, dentist_profile: colleague)
      book('10:30')
      get path

      expect(grid).to include('Ерлан Врачев', 'Мадина Коллегова', '10:00–13:00, 14:00–18:00', '10:30 Айгерим Пациентова')
    end

    it 'leaves declined and called off requests to «Заявки»' do
      book('10:30').update!(status: :cancelled)
      get path

      expect(response.body).not_to include('Пациентова')
    end

    it 'opens a visit with the answers that fit, as a panel of its own', :aggregate_failures do
      visit = book('10:30')
      get path(visit: visit.id), headers: { 'Turbo-Frame' => 'calendar_panel' }

      expect(page.at_css('turbo-frame#calendar_panel').text).to include('Айгерим Пациентова', '10:30–11:00', 'Подтвердить')
      expect(page.at_css('header')).to be_nil
    end

    it 'marks a day off and offers nothing free on it', :aggregate_failures do
      profile.days_off.create!(starts_on: monday, ends_on: monday)
      get path

      expect(grid).to include('Выходной')
      expect(page.css('main').text).not_to include('Свободно')
    end

    it 'shows one doctor’s week, Monday to Sunday', :aggregate_failures do
      book('16:00')
      get path(view: 'week', dentist: profile.id)

      expect(page.css('[data-calendar-grid] p.font-semibold').size).to eq(7)
      expect(grid).to include('16:00 Айгерим Пациентова')
    end

    it 'takes any date in the address for a date near today', :aggregate_failures do
      ['сегодня', '9999-01-01', ''].each do |date|
        get path(date:)
        expect(response).to have_http_status(:ok)
      end
    end

    it 'reads in Kazakh' do
      get "/kk#{path}"

      expect(page.css('main').text).to include('Бүгін', 'Апта', 'Бос')
    end
  end

  describe 'a doctor of two clinics' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before do
      join(other_clinic)
      book('11:00', clinic: other_clinic, patient: other_patient, comment: 'болит зуб')
    end

    it 'is only busy in the other clinic’s calendar: no name, no clinic, no link', :aggregate_failures do
      visit = Appointment.last
      login_as(owner)
      get path(visit: visit.id)

      expect(grid).to include('11:00 Занят в другом месте')
      expect(response.body).not_to match(/Чужаков|Секрет|болит|Dent|#{visit.id}(?!")/)
      expect(page.at_css('[data-calendar-sheet]')).to be_nil
    end

    it 'sees all of it in their own day, with the clinic of each visit', :aggregate_failures do
      book('10:00')
      login_as(doctor_user)
      get "/account/my-day?date=#{monday.iso8601}"

      expect(grid).to include('10:00 Айгерим Пациентова', '11:00 Секрет Чужаков')
      expect(page.css('main ul').text).to include('Smile', 'Dent')
    end
  end

  describe 'everybody else' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'does not open the calendar of a clinic they do not run', :aggregate_failures do
      [stranger, doctor_user, patient].each do |user|
        login_as(user)
        get path
        expect(response).to redirect_to('/account/calendar')
      end
    end

    it 'sends each to their own place', :aggregate_failures do
      get '/account/calendar'
      expect(response).to redirect_to('/account')

      login_as(doctor_user)
      get '/account/calendar'
      expect(response).to redirect_to('/account/my-day')

      login_as(patient)
      get '/account/my-day'
      expect(response).to redirect_to('/account')
    end
  end

  it 'asks the database a fixed number of times, however many doctors', :aggregate_failures do
    login_as(owner)
    get path
    count = lambda do
      queries = 0
      counter = ->(*, payload) { queries += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached] }
      ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { get path }
      queries
    end
    one = count.call
    4.times { |index| join(clinic, dentist_profile: DentistProfile.create!(user: person("Врач#{index}", 'Новый'), status: :approved)) }

    expect(count.call).to eq(one)
  end
end
