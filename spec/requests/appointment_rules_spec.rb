# frozen_string_literal: true

require 'rails_helper'

# What may be booked, closed and called off, and who hears about it.
# rubocop:disable-next RSpec/MultipleMemoizedHelpers -- the cast of a booking
RSpec.describe 'Appointment rules', type: :request do
  include ActiveJob::TestHelper

  let(:sent) { [] }
  let(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000301',
                   email: 'rules@example.com', status: :approved)
  end
  let(:dentist) do
    user = User.create!(first_name: 'Асель', last_name: 'Серик', telegram_id: 810_001, password: 'password123')
    DentistProfile.create!(user:, status: :approved)
  end
  let!(:membership) do
    ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
  end
  let(:owner) do
    User.create!(first_name: 'Ольга', telegram_id: 810_002, password: 'password123').tap do |user|
      ClinicAdmin.create!(clinic:, user:, status: :active, role: :owner)
    end
  end
  let(:patient) { User.create!(first_name: 'Мадина', telegram_id: 810_003, password: 'password123') }

  before do
    allow(Auth::Services::TelegramBot).to receive(:configured?).and_return(true)
    allow(Auth::Services::TelegramBot).to receive(:send_message) { |chat_id:, text:, **| sent << [chat_id, text] }
    owner
  end

  def tomorrow_at(hour) = Date.tomorrow.in_time_zone + hour.hours

  def book(status: :pending, at: tomorrow_at(10))
    Appointment.create!(dentist_profile: dentist, clinic:, patient:, requested_at: at, status:)
  end

  def change(appointment, status, by:)
    Appointments::Services::StatusChange.new(user: by, appointment:, status:, source: 'web').call
  end

  def to(chat_id) = sent.select { |id, _| id == chat_id }.map(&:last)

  describe 'a doctor taken off the team' do
    def dismiss
      perform_enqueued_jobs do
        Clinics::Services::ClinicMembershipsManager.new.dismiss(user: owner, membership:)
      end
    end

    it 'closes the visits still to come and tells each patient why' do
      pending_visit = book
      confirmed = book(at: tomorrow_at(11))
      confirmed.update!(status: :confirmed)
      sent.clear

      dismiss

      expect(pending_visit.reload).to be_rejected
      expect(confirmed.reload).to be_cancelled
      expect(to(810_003).size).to eq(2)
      expect(to(810_003)).to all(include('больше не принимает'))
    end

    it 'leaves a request from before that anyone can still close, and nobody can confirm' do
      stale = book
      membership.delete

      expect(change(stale, 'confirmed', by: owner)).not_to be_success
      expect(change(stale.reload, 'cancelled', by: patient)).to be_success
    end

    it 'does not stop the patient from deleting their account' do
      book
      membership.delete

      expect(Auth::Services::AccountDeletion.new(patient).call).to be_deleted
    end

    it 'says «отменена» to the patient only when the visit was cancelled' do
      visit = book
      allow_any_instance_of(Appointments::Services::StatusChange).to receive(:call) # rubocop:disable RSpec/AnyInstance
        .and_return(Appointments::Services::StatusChange::Result.new(appointment: nil, error_code: 'X', field: nil, errors: nil))
      login_as(patient)

      delete "/visits/#{visit.id}"
      follow_redirect!

      expect(response.body).to include('Не получилось отменить')
      expect(response.body).not_to include('Запись отменена.')
    end
  end

  describe 'a patient calling off a visit' do
    it 'tells the dentist and the clinic admins' do
      visit = book
      sent.clear

      perform_enqueued_jobs { change(visit, 'cancelled', by: patient) }

      expect(to(810_001)).to contain_exactly(a_string_including('Пациент отменил запись'))
      expect(to(810_002)).to contain_exactly(a_string_including('Пациент отменил запись'))
    end

    it 'tells them too when the patient deletes the account' do
      book
      sent.clear

      perform_enqueued_jobs { Auth::Services::AccountDeletion.new(patient).call }

      expect(to(810_002)).to contain_exactly(a_string_including('Пациент отменил запись'))
    end

    it 'does not tell the clinic about its own cancellation' do
      visit = book
      sent.clear

      perform_enqueued_jobs { change(visit, 'cancelled', by: owner) }

      # The patient, and the dentist the admin answered for.
      expect(sent.map(&:first)).to contain_exactly(810_003, 810_001)
    end
  end

  describe 'completing and reviewing' do
    it 'refuses «приём состоялся» before the time of the visit' do
      visit = book
      change(visit, 'confirmed', by: owner)

      result = change(visit, 'completed', by: owner)

      expect(result.error_code).to eq('APPOINTMENT_NOT_YET_HAPPENED')
      expect(visit.reload).to be_confirmed
      expect(InboxHelper.instance_method(:request_actions).bind_call(Object.new.extend(InboxHelper), visit))
        .to eq(%w[cancelled])
    end

    it 'allows it once the time has passed' do
      visit = book
      change(visit, 'confirmed', by: owner)

      travel_to(visit.requested_at + 1.hour) do
        expect(change(visit, 'completed', by: owner)).to be_success
      end
    end

    it 'takes no review for a visit still ahead, even one already marked completed' do
      visit = book
      visit.update_column(:status, 'completed') # rubocop:disable Rails/SkipsModelValidations

      review = visit.build_review(author: patient, reviewable: dentist, rating: 5)

      expect(review).not_to be_valid
    end

    it 'leaves the rating for the patient to choose' do
      visit = book(at: tomorrow_at(10))
      visit.update_column(:status, 'completed') # rubocop:disable Rails/SkipsModelValidations
      login_as(patient)

      travel_to(visit.requested_at + 1.day) { get "/appointments/#{visit.id}/review/new" }

      radios = response.parsed_body.css('input[name="review[rating]"]')
      expect(radios.size).to eq(5)
      expect(radios).to all(satisfy { |radio| !radio['checked'] && radio['required'] })
    end
  end

  describe 'a clinic with no schedule' do
    def request_for(time)
      Appointment.new(dentist_profile: dentist, clinic:, patient:, requested_at: time, status: :pending)
    end

    it 'refuses the past, the far future and the middle of the night' do
      [Time.zone.parse('2020-01-01 10:00'), Time.zone.parse('2099-01-01 10:00'), tomorrow_at(3),
       1.day.ago, tomorrow_at(10) + 17.minutes].each do |time|
        expect(request_for(time)).not_to be_valid, time.to_s
      end
    end

    it 'takes the half hours the form offers' do
      expect(request_for(tomorrow_at(9))).to be_valid
      expect(request_for(tomorrow_at(20))).to be_valid
    end

    it "takes nothing on the dentist's day off" do
      DayOff.create!(dentist_profile: dentist, starts_on: Date.tomorrow, ends_on: Date.tomorrow)

      expect(request_for(tomorrow_at(10))).not_to be_valid
    end
  end
end
