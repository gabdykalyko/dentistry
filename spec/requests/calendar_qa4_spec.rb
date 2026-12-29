# frozen_string_literal: true

require 'rails_helper'

# Findings of the independent check before the calendar's release (QA4), by
# their numbers.
RSpec.describe 'Calendar, findings before release', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  include ActiveJob::TestHelper

  let(:owner) { person('Гульнара') }
  let(:doctor_user) { person('Ерлан') }
  let(:patient) { person('Айгерим') }
  let!(:clinic) do
    Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: 'qa4@example.com',
                   status: :approved).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved, procedures_confirmed_at: Time.current) }
  let!(:membership) do
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active).tap do |record|
      record.work_schedules.create!(weekday: 1, starts_at: '09:00', ends_at: '18:00')
    end
  end
  let(:monday) { (Date.current + 7).next_occurring(:monday) }
  let(:entered) do
    Appointment.create!(dentist_profile: profile, clinic:, entered_by: owner, guest_name: 'Камила Звонкова', guest_phone: '+77011234567',
                        requested_at: at('11:00'), scheduled_at: at('11:00'), status: :confirmed)
  end
  let(:calendar) { "/account/calendar/#{clinic.id}" }

  before { allow(Rails.configuration.x).to receive_messages(patient_entry: true, demo_data: false) }

  def person(first_name) = User.create!(first_name:, last_name: 'Тестов', telegram_id: rand(10**9), password: 'password123')
  def at(time, date = monday) = Time.zone.parse("#{date} #{time}")
  def page = response.parsed_body

  def telegram_texts
    perform_enqueued_jobs(only: AppointmentNotificationJob)
    sent = enqueued_jobs.select { |job| job['job_class'] == 'TelegramMessageJob' }
    sent.to_h { |job| job['arguments'].first.values_at('chat_id', 'text') }
  end

  describe 'a written-in patient in Telegram (2)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before do
      entered
      clear_enqueued_jobs
      login_as(owner)
    end

    it 'is not named when the clinic moves the visit: the time and a link are', :aggregate_failures do
      patch "#{calendar}/visits/#{entered.id}", params: { to: monday, time: '15:00', minutes: 30 }
      text = telegram_texts.fetch(doctor_user.telegram_id)

      expect(text).to include('перенесла запись к вам', '15:00', "/account/inbox/#{entered.id}")
      expect(text).not_to match(/Камила|Звонкова|7011234567/)
    end

    it 'is not named when the clinic calls it off, in Kazakh either', :aggregate_failures do
      doctor_user.update!(locale: 'kk')
      patch "/account/inbox/#{entered.id}", params: { status: 'cancelled' }
      text = telegram_texts.fetch(doctor_user.telegram_id)

      expect(text).to include("/account/inbox/#{entered.id}")
      expect(text).not_to match(/Камила|Звонкова|translation/i)
    end

    it 'has a text for every message a clinic can get, in both languages' do
      %i[ru kk].each do |locale|
        expect(I18n.t('notifications.clinic_unnamed', locale:).keys).to match_array(I18n.t('notifications.clinic', locale:).keys)
      end
    end

    it 'leaves no text of any message in the log' do
      log = StringIO.new
      allow(ActiveJob::Base).to receive(:logger).and_return(ActiveSupport::TaggedLogging.new(ActiveSupport::Logger.new(log)))
      TelegramMessageJob.perform_later(chat_id: 1, text: 'Новая заявка: Айгерим')

      expect(log.string).to include('TelegramMessageJob').and(satisfy { |text| text.exclude?('Айгерим') })
    end
  end

  describe 'the form when the day or the doctor changes (3)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    # What is typed is carried over in the page (shared/lib/calendar.ts), so the
    # address the form asks for must have no place for it.
    it 'reloads by an address without the patient' do
      login_as(owner)
      get "#{calendar}?new=1&date=#{monday}"

      expect(page.css('[data-calendar-reload]').pluck('data-calendar-reload').uniq.join).not_to match(/guest|phone|name|minutes|service/)
    end
  end

  describe 'choosing a time inside a free stretch, as on a phone (4)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    def tap_free(path)
      get "#{path}?date=#{monday}"
      get page.css('li a[href*="at="]').first['href']
    end

    it 'lets a doctor close an hour in the middle of an empty day', :aggregate_failures do
      login_as(doctor_user)
      tap_free('/account/my-day')
      expect(page.css('select[name=start] option').map(&:text)).to start_with('09:00').and(end_with('17:30'))
      expect(page.css('select[name=finish] option').map(&:text)).to end_with('18:00')

      post '/account/my-day/busy', params: { at: "#{monday}T09:00", until: 18 * 60, start: 14 * 60, finish: 15 * 60 }
      expect(BusyTime.sole).to have_attributes(starts_at: at('14:00'), ends_at: at('15:00'))
    end

    it 'does the same for the clinic, with writing patients in switched off too', :aggregate_failures do
      allow(Rails.configuration.x).to receive(:patient_entry).and_return(false)
      login_as(owner)
      tap_free(calendar)
      expect(page.css('select[name=start], select[name=finish]').size).to eq(2)

      post "#{calendar}/busy", params: { at: "#{monday}T09:00", for: profile.id, until: 18 * 60, start: 900, finish: 1080 }
      expect(BusyTime.sole).to have_attributes(starts_at: at('15:00'), ends_at: at('18:00'), clinic:)
    end

    it 'writes a patient in at the chosen half hour', :aggregate_failures do
      login_as(owner)
      tap_free(calendar)
      expect(page.css('select[name=start]').size).to eq(1)

      post "#{calendar}/visits", params: { at: "#{monday}T09:00", for: profile.id, until: 1080, start: 14 * 60,
                                           guest_name: 'Камила', guest_phone: '87011234567', minutes: 30 }
      expect(Appointment.sole.requested_at).to eq(at('14:00'))
    end

    it 'keeps the choice and says why when the end is not after the start', :aggregate_failures do
      login_as(doctor_user)
      post '/account/my-day/busy', params: { at: "#{monday}T09:00", until: 18 * 60, start: 15 * 60, finish: 14 * 60 }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('clinic_calendar.end_before_start'))
      expect(page.at_css('select[name=start] option[selected]').text).to eq('15:00')
    end
  end

  describe 'a doctor taken off the team (5)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:own) { Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: at('13:00'), status: :confirmed) }
    let(:service) { Service.create!(name: 'Лечение каналов', category: 'therapy') }

    def incoming
      body = graphql_request(query: '{ incomingAppointmentRequests { patientName patientPhone } }')
      body.dig('data', 'incomingAppointmentRequests').flat_map(&:values).compact
    end

    # Both visits happened, then the doctor left.
    before do
      entered.update!(service:)
      own
      travel_to(at('19:00'))
      membership.destroy!
      login_as(User.find(doctor_user.id))
    end

    it 'keeps the time and the procedure of whom the clinic wrote in, not the name', :aggregate_failures do
      ["/account/my-day?date=#{monday}", "/account/my-day?date=#{monday}&visit=#{entered.id}", '/account/inbox',
       "/account/inbox/#{entered.id}"].each do |path|
        get path
        expect(response).to have_http_status(:ok)
        expect(response.body).not_to match(/Камила|Звонкова|7011234567/)
      end
      get "/account/my-day?date=#{monday}"
      expect(page.at_css('[data-calendar-grid]').text).to include('11:00 Пациент')
      get "/account/my-day?date=#{monday}&visit=#{entered.id}"
      expect(page.at_css('#calendar_panel').text).to include('Лечение каналов', '11:00–11:30')
      expect(incoming.join).not_to match(/Камила|7011234567/)
    end

    it 'still sees who booked with them on the site', :aggregate_failures do
      get "/account/my-day?date=#{monday}"
      expect(response.body).to include('Айгерим')
      expect(incoming).to include('Айгерим Тестов')
    end

    it 'does not change what the clinic sees, or the doctor once they are back', :aggregate_failures do
      login_as(owner)
      get "#{calendar}?date=#{monday}"
      expect(response.body).to include('Камила Звонкова')

      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active)
      login_as(User.find(doctor_user.id))
      get "/account/my-day?date=#{monday}"
      expect(response.body).to include('Камила Звонкова')
    end
  end

  it 'never takes a patient’s name in a page past that rule (5)' do
    direct = Rails.root.glob('app/views/{account,cabinet}/**/*.erb').select do |file|
      file.read.match?(/\.patient_(name|phone)|guest_(name|phone)\b(?!\])/)
    end

    expect(direct.map { |file| file.basename.to_s }).to contain_exactly('_new_visit.html.erb')
  end

  describe 'past midnight (7)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'goes on at the top of the next day, for both kinds', :aggregate_failures do
      membership.work_schedules.create!(weekday: 2, starts_at: '00:00', ends_at: '06:00')
      BusyTime.create!(dentist_profile: profile, clinic:, starts_at: at('23:00'), ends_at: at('02:00', monday + 1))
      login_as(owner)
      get "#{calendar}?date=#{monday + 1}"

      block = page.at_css('[data-calendar-grid] a[href*="busy="]')
      expect(block['aria-label']).to eq('00:00–02:00, Занято')
      expect(page.css('[data-calendar-cell]').first['href']).to include('T02%3A00')

      get "#{calendar}?date=#{monday}&view=week"
      expect(page.css('[data-calendar-grid] a[href*="busy="]').pluck('aria-label')).to eq(['23:00–00:00, Занято', '00:00–02:00, Занято'])
    end
  end

  describe 'the row PostgreSQL refused (9)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'is not quoted in the error' do
      raw = entered.attributes.merge('id' => SecureRandom.uuid, 'clinic_id' => nil)
      insert = -> { Appointment.insert!(raw) } # rubocop:disable Rails/SkipsModelValidations -- the database's own words are what is tested

      expect(&insert).to raise_error(ActiveRecord::NotNullViolation, /clinic_id/) { |error| expect(error.cause.message).not_to match(/Камила|DETAIL/) }
    end
  end

  describe 'broken parameters (10)' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { login_as(owner) }

    it 'are as good as not sent', :aggregate_failures do
      ["#{calendar}?to[]=1&new=1", "#{calendar}?date[]=1", "#{calendar}?dentist[a]=1&view=week", "#{calendar}?new=1&to=%00",
       "#{calendar}?at[]=1&for[]=2", "#{calendar}?visit[]=1&move=1"].each do |path|
        get path
        expect(response).to have_http_status(:ok), path
      end
      post "#{calendar}/known-patients", params: { guest_phone: { x: '87011234567' } }
      expect(response).to have_http_status(:ok)
      post "#{calendar}/visits",
           params: { at: "#{monday}T11:00", for: profile.id, guest_name: "Ка\0мила", guest_phone: '87011234567', minutes: 30 }
      expect(response).to have_http_status(:unprocessable_content)
      patch "#{calendar}/visits/#{entered.id}", params: { to: ['1'], time: { a: 1 }, minutes: 30 }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
