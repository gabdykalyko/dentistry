# frozen_string_literal: true

require 'rails_helper'

# A visit takes as long as the clinic says: patients are offered only times it
# fits into, and nothing else of the doctor's may stand inside it.
RSpec.describe 'Visit length', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { person('Гульнара') }
  let(:patient) { person('Айгерим') }
  let(:other_patient) { person('Мадина') }
  let!(:clinic) do
    Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000412', email: 'length@example.com',
                   status: :approved).tap { |record| ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner) }
  end
  let!(:profile) { DentistProfile.create!(user: person('Ерлан'), status: :approved, procedures_confirmed_at: Time.current) }
  let!(:membership) do
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active).tap do |record|
      [%w[10:00 13:00], %w[14:00 16:00]].each { |starts_at, ends_at| record.work_schedules.create!(weekday: 1, starts_at:, ends_at:) }
    end
  end
  let!(:service) do
    Service.create!(name: 'Лечение каналов', category: 'therapy').tap { |record| profile.dentist_services.create!(service: record) }
  end
  let(:monday) { (Date.current + 7).next_occurring(:monday) }
  let(:lengths_path) { "/account/clinics/#{clinic.id}/doctors/#{membership.id}/lengths" }

  def person(first_name) = User.create!(first_name:, last_name: 'Тестов', telegram_id: rand(10**9), password: 'password123')
  def at(time) = Time.zone.parse("#{monday} #{time}")

  def book(time, minutes: 30, patient: self.patient)
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: at(time), duration_minutes: minutes)
  end

  def slots(service: nil)
    query = <<~GRAPHQL
      query($d: ID!, $c: ID!, $s: ID, $f: ISO8601Date) {
        availableSlots(dentistProfileId: $d, clinicId: $c, serviceId: $s, from: $f) { times }
      }
    GRAPHQL
    body = graphql_request(query:, variables: { d: profile.id, c: clinic.id, s: service&.id, f: monday })
    body.dig('data', 'availableSlots', 0, 'times').to_a.map { |time| Time.zone.parse(time).strftime('%H:%M') }
  end

  def request(time, service: self.service)
    input = { dentistProfileId: profile.id, clinicId: clinic.id, requestedAt: at(time).iso8601, serviceId: service&.id }
    graphql_request(query: <<~GRAPHQL, variables: { input: }).dig('data', 'createAppointmentRequest', 'errors')
      mutation($input: CreateAppointmentRequestInput!) { createAppointmentRequest(input: $input) { errors { code } } }
    GRAPHQL
  end

  describe 'set by the clinic for a procedure' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { membership.visit_lengths.create!(service:, minutes: 90) }

    it 'offers only times it fits into, before the break, the end and other visits', :aggregate_failures do
      book('11:30')

      expect(slots(service:)).to eq(%w[10:00 14:00 14:30])
      expect(slots).to include('10:30', '12:30', '15:30')
    end

    it 'books that length and that procedure, whatever time was sent', :aggregate_failures do
      login_as(patient)
      expect(request('12:00')).to eq([{ 'code' => 'SLOT_UNAVAILABLE' }])
      expect(request('10:00')).to eq([])
      expect(Appointment.last).to have_attributes(duration_minutes: 90, service:)
      expect(slots).not_to include('10:00', '10:30', '11:00')
      expect(slots).to include('11:30')
    end

    it 'is asked for by the procedure’s page: its times, links and «ещё»', :aggregate_failures do
      clinic.clinic_services.create!(service:, price_from: 20_000)
      get "/dentist/#{profile.id}?service=#{service.slug}"
      expect(JSON.parse(response.parsed_body.at_css('[data-island="booking-form"]')['data-props'])['service']['id']).to eq(service.id)

      get "/slots/#{membership.id}?service=#{service.slug}&from=#{monday}"
      links = response.parsed_body.css('[data-slot-at]')
      expect(links.map { |link| link.text.strip }).to eq(%w[10:00 10:30 11:00 11:30 14:00 14:30])
      expect(links.first['data-slot-service-id']).to eq(service.id)
      expect(links.first['href']).to include("service=#{service.slug}")
    end

    it 'does not hold for a procedure the doctor does not do' do
      login_as(patient)
      request('10:00', service: Service.create!(name: 'Брекеты', category: 'orthodontics'))

      expect(Appointment.last).to have_attributes(duration_minutes: 30, service: nil)
    end
  end

  describe 'in the database' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'keeps another visit out of the whole of a long one, not of what comes after', :aggregate_failures do
      book('10:00', minutes: 120)
      inside = Appointment.new(patient: other_patient, dentist_profile: profile, clinic:, requested_at: at('11:30'))

      expect { inside.save!(validate: false) }.to raise_error(ActiveRecord::ExclusionViolation, /appointments_dentist_time_free/)
      expect(book('12:00', patient: other_patient)).to be_persisted
    end

    it 'keeps «занято» out of it too' do
      book('10:00', minutes: 120)
      busy = BusyTime.new(dentist_profile: profile, clinic:, starts_at: at('11:30'), ends_at: at('12:30'))

      expect(busy.save).to be(false)
    end

    it 'refuses a length that is not in half hours', :aggregate_failures do
      [0, 45, 510].each do |minutes|
        visit = Appointment.new(patient:, dentist_profile: profile, clinic:, requested_at: at('10:00'), duration_minutes: minutes)
        expect(visit).not_to be_valid
        expect { Appointment.transaction(requires_new: true) { visit.save!(validate: false) } }.to raise_error(ActiveRecord::StatementInvalid)
      end
    end
  end

  describe 'the clinic’s page' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'sets a length and takes it back with half an hour', :aggregate_failures do
      login_as(owner)
      get lengths_path
      expect(response.body).to include('Лечение каналов')

      patch lengths_path, params: { minutes: { service.id => '120' } }
      expect(membership.visit_lengths.sole).to have_attributes(minutes: 120, service:)
      patch lengths_path, params: { minutes: { service.id => '30' } }
      expect(membership.visit_lengths).to be_empty
    end

    it 'is closed to everybody else, the doctor included', :aggregate_failures do
      [profile.user, patient].each do |user|
        login_as(user)
        patch lengths_path, params: { minutes: { service.id => '120' } }
        expect(response).to redirect_to('/account/clinics')
      end
      expect(VisitLength.count).to eq(0)
    end

    it 'counts a long visit as outside hours it runs over', :aggregate_failures do
      book('14:00', minutes: 120)
      login_as(owner)
      week = { '1' => { '0' => { from: '10:00', to: '15:00' } } }
      patch "/account/clinics/#{clinic.id}/doctors/#{membership.id}/hours", params: { week: }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('hours.save_anyway'))
    end
  end

  it 'takes its real height and its procedure in the calendar', :aggregate_failures do
    book('10:00', minutes: 90).update!(service:)
    login_as(owner)
    get "/account/calendar/#{clinic.id}?date=#{monday}"

    block = response.parsed_body.at_css('[data-calendar-grid] a[href*="visit="]')
    expect(block['aria-label']).to start_with('10:00–11:30, Айгерим Тестов, Лечение каналов')
    expect(block['style']).to include('height:calc(6.75rem')
  end
end
