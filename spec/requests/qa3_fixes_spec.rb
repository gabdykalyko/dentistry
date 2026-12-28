# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/seeds/procedures')

# Findings of the independent check of 2026-12-29, before real clinics.
RSpec.describe 'QA3 findings', type: :request do
  def clinic(name: 'Smile City', hours: false)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000303',
                   email: 'qa3@example.com', status: :approved).tap do |record|
      (0..6).each { |weekday| record.opening_hours.create!(weekday:, opens_at: '09:00', closes_at: '18:00') } if hours
    end
  end

  def person(first_name:, last_name: 'Нур')
    User.create!(first_name:, last_name:, password: 'password123', telegram_id: next_telegram_id)
  end

  def doctor(at:, first_name: 'Марат', status: :approved)
    DentistProfile.create!(user: person(first_name:), status:).tap do |profile|
      ClinicMembership.create!(clinic: at, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end

  def owner_of(record)
    person(first_name: 'Ольга').tap { |user| ClinicAdmin.create!(clinic: record, user:, role: :owner, status: :active) }
  end

  def booking_props(dentist)
    get "/dentist/#{dentist.id}"
    JSON.parse(response.parsed_body.at_css('[data-island="booking-form"]')['data-props'])
  end

  describe 'a dentist a moderator has not approved' do
    let(:place) { clinic(hours: true) }
    let!(:approved) { doctor(at: place, first_name: 'Алия') }
    let!(:waiting) { doctor(at: place, first_name: 'Борис', status: :pending) }
    let!(:rejected) { doctor(at: place, first_name: 'Виктор', status: :rejected) }

    it 'is not on the clinic page' do
      get "/clinic/#{place.id}"

      expect(response.body).to include(approved.user.full_name)
      expect(response.body).not_to include(waiting.user.full_name)
      expect(response.body).not_to include(rejected.user.full_name)
      expect(response.body).not_to include(waiting.id, rejected.id)
    end

    it 'is not among the clinic dentists the API gives a guest' do
      post '/graphql', params: { query: "{ clinic(id: \"#{place.id}\") { dentists { id } } }" }, as: :json

      ids = response.parsed_body.dig('data', 'clinic', 'dentists').pluck('id')
      expect(ids).to eq([approved.id])
    end
  end

  describe 'two administrators saving hours at once' do
    let(:place) { clinic }
    let(:owner) { owner_of(place) }
    let(:week) { { '1' => { '0' => { from: '10:00', to: '14:00' } } } }

    before do
      login_as(owner)
    end

    # The other save lands after this one has checked the form's version and
    # before it writes.
    def other_admin_saves(records, from:, to:)
      # rubocop:disable-next RSpec/AnyInstance -- the other save happens inside the request
      allow_any_instance_of(Account::HoursController).to receive(:outside).and_wrap_original do
        records.create!(weekday: 1, from => '09:00', to => '18:00')
        []
      end
    end

    def saved_version(records, from:, to:)
      Clinics::Services::WeekHours.version(records.to_a, from:, to:)
    end

    it 'tells the second one the clinic hours changed, and keeps the first save' do
      version = saved_version(place.opening_hours, from: :opens_at, to: :closes_at)
      other_admin_saves(place.opening_hours, from: :opens_at, to: :closes_at)

      patch "/account/clinics/#{place.id}/hours", params: { week:, version: }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('hours.stale'))
      expect(response.body).to include('10:00')
      expect(place.opening_hours.reload.map(&:to_range_s)).to eq(['09:00–18:00'])
    end

    it 'does the same for a doctor\'s hours' do
      membership = doctor(at: place).clinic_memberships.first
      version = saved_version(membership.work_schedules, from: :starts_at, to: :ends_at)
      other_admin_saves(membership.work_schedules, from: :starts_at, to: :ends_at)

      patch "/account/clinics/#{place.id}/doctors/#{membership.id}/hours", params: { week:, version: }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('hours.stale'))
      expect(membership.work_schedules.reload.map(&:to_range_s)).to eq(['09:00–18:00'])
    end
  end

  describe 'what the front page buttons say, typed into search' do
    before do
      ProcedureCatalogue::ENTRIES.each do |entry|
        Service.find_or_create_by!(slug: entry.slug) do |service|
          service.assign_attributes(name: entry.name, name_kk: entry.name_kk, category: entry.category,
                                    keywords: entry.keywords)
        end
      end
    end

    HomeController::PROBLEMS.each do |problem|
      it "finds the procedure behind «#{problem[:key]}» in both languages" do
        %i[ru kk].each do |locale|
          label = I18n.t("home.problems.#{problem[:key]}", locale:)

          expect(Service.matching(label).pluck(:slug)).to include(problem[:service]), "#{locale}: #{label}"
        end
      end
    end

    it 'finds the other everyday phrases' do
      expect(Service.matching('удалить зуб мудрости').pluck(:slug)).to include('udalenie-zuba-mudrosti')
      expect(Service.matching('тіс жұлу').pluck(:slug)).to include('udalenie-zuba')
      expect(Service.matching('кровоточат десны').pluck(:slug)).to include('lechenie-desen')
    end

    it 'reads «кт» as CT, not as two letters inside any word' do
      expect(Service.matching('кт').pluck(:slug)).to eq(['kompyuternaya-tomografiya-kt'])

      doctor(at: clinic(name: 'Доктор Дент'), first_name: 'Виктор')
      expect(DentistProfile.search('кт')).to be_empty
    end
  end

  describe 'booking a dentist whose clinic publishes no hours' do
    let(:place) { clinic }
    let(:dentist) { doctor(at: place) }

    before { travel_to Time.zone.local(2027, 1, 11, 8, 0) }

    it 'offers neither the day off nor a taken time' do
      DayOff.create!(dentist_profile: dentist, starts_on: Date.new(2027, 1, 12), ends_on: Date.new(2027, 1, 12))
      Appointment.create!(patient: person(first_name: 'Пациент'), dentist_profile: dentist, clinic: place,
                          requested_at: Time.zone.local(2027, 1, 13, 10, 0))

      days = booking_props(dentist)['clinics'].first['freeTimes']
      by_day = days.to_h { |day| [day['date'], day['times']] }

      expect(by_day.keys).to include('2027-01-13')
      expect(by_day.keys).not_to include('2027-01-12')
      expect(by_day['2027-01-13']).not_to include('2027-01-13T10:00:00+05:00')
      expect(by_day['2027-01-13']).to include('2027-01-13T09:00:00+05:00', '2027-01-13T20:00:00+05:00')
    end

    it 'leaves a clinic with hours to the slots' do
      expect(booking_props(doctor(at: clinic(hours: true)))['clinics'].first).not_to have_key('freeTimes')
    end
  end

  describe 'messages to the patient' do
    it 'link to their visits' do
      %i[ru kk].product(%w[confirmed rejected cancelled dentist_left reminder]).each do |locale, event|
        expect(I18n.t("notifications.patient.#{event}", locale:)).to include('{url}'), "#{locale} #{event}"
      end
    end
  end

  describe 'the doctor\'s schedule' do
    it 'reads «until midnight» as it was typed' do
      place = clinic
      dentist = doctor(at: place)
      dentist.clinic_memberships.first.work_schedules.create!(weekday: 1, starts_at: '09:00', ends_at: '23:59')
      login_as(dentist.user)

      get '/account/schedule'

      expect(response.body).to include('09:00–00:00')
      expect(response.body).not_to include('23:59')
    end
  end

  describe 'a clinic that opens later today' do
    it 'says «сегодня», not the weekday' do
      place = clinic(hours: true)
      travel_to Time.zone.local(2027, 1, 12, 0, 40)

      get "/clinic/#{place.id}"
      expect(response.body).to include('откроется сегодня в 09:00')

      get "/kk/clinic/#{place.id}"
      expect(response.body).to include('Жабық · бүгін 09:00 ашылады')
    end
  end

  describe 'a clinic whose name starts with «Клиника»' do
    it 'is not called «Клиника «Клиника …»' do
      place = clinic(name: 'Клиника «Алма Дент»')

      get "/clinic/#{place.id}"
      expect(response.body).not_to match(/Клиника «Клиника|клинику «Клиника/i)

      expect(place.bare_name).to eq('Алма Дент')
      expect(Clinic.new(name: 'Клиника на Абая').bare_name).to eq('Клиника на Абая')
      expect(Clinic.new(name: 'Клиника Доктора Ли').bare_name).to eq('Доктора Ли')
      expect(Clinic.new(name: 'Smile City').bare_name).to eq('Smile City')
    end
  end

  describe 'a rejected clinic with no support number set' do
    it 'is not told to write to us, with nowhere to write' do
      place = clinic
      place.update!(status: :rejected, rejection_reason: 'Нет лицензии')
      login_as(owner_of(place))

      get "/account/clinics/#{place.id}"

      expect(response.body).to include('отправьте на проверку снова.')
      expect(response.body).not_to include('напишите нам')
    end
  end
end
