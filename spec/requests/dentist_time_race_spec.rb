# frozen_string_literal: true

require 'rails_helper'

# Two people taking the same time in the same moment, on two real connections:
# exactly one gets it. Outside the usual test transaction, so it cleans up.
RSpec.describe 'Two at once for one doctor', type: :model do
  self.use_transactional_tests = false

  let(:doctor) { person('Ерлан') }
  let(:clinic) do
    Clinic.create!(name: 'Race', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000999', email: 'race@example.com',
                   status: :approved)
  end
  let(:profile) { DentistProfile.create!(user: doctor, status: :approved) }
  let(:time) { (Date.current + 7).in_time_zone.change(hour: 11) }
  let(:patients) { [person('Айгерим'), person('Мадина')] }

  before { ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active) }

  after do
    [Appointment, BusyTime, DayOff, AnalyticsEvent].each(&:delete_all)
    clinic.destroy!
    User.destroy_all
  end

  def person(first_name) = User.create!(first_name:, telegram_id: rand(10**9), password: 'password123')

  # Both blocks start together; how many said they succeeded.
  def race(*attempts)
    gate = Concurrent::CyclicBarrier.new(attempts.size)
    attempts.map do |attempt|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          gate.wait
          attempt.call
        end
      end
    end.map(&:value).count(true)
  end

  def request(patient, at: time)
    lambda do
      Appointments::Services::RequestCreator.new(signed_in: patient, dentist_profile: DentistProfile.find(profile.id), clinic:,
                                                 requested_at: at).call.success?
    end
  end

  def busy(from: time)
    -> { BusyTime.new(dentist_profile_id: profile.id, clinic:, starts_at: from, ends_at: from + 1.hour).save }
  end

  it 'gives a time to one of two patients', :aggregate_failures do
    5.times do |day|
      expect(race(*patients.map { |patient| request(patient, at: time + day.days) })).to eq(1)
    end
    expect(Appointment.count).to eq(5)
  end

  # The administrator on the phone and a patient on the site.
  it 'gives it to the online patient or to the caller the clinic writes in', :aggregate_failures do
    allow(Rails.configuration.x).to receive_messages(patient_entry: true, demo_data: false)
    ClinicAdmin.create!(clinic:, user: doctor, status: :active, role: :owner)
    membership = clinic.clinic_memberships.sole
    5.times do |day|
      at = time + day.days
      entry = lambda do
        Appointments::Services::PatientEntry.new(user: doctor, membership: ClinicMembership.find(membership.id))
                                            .call(starts_at: at - 30.minutes, minutes: 60, name: 'Камила', phone: '87011234567').success?
      end
      expect(race(request(patients.first, at:), entry)).to eq(1)
    end
    expect(Appointment.count).to eq(5)
  end

  # QA4, finding 6: both used to pass, and the clinic closed the day without a
  # word about the request on it.
  it 'either lists the booking to whoever closes the day or refuses it', :aggregate_failures do
    8.times do |day|
      at = time + day.days
      closing = lambda do
        Dentists::Services::DaysOff.new(DentistProfile.find(profile.id), clinic:).add(starts_on: at.to_date, ends_on: at.to_date).success?
      end
      expect(race(request(patients.first, at:), closing)).to eq(1)
    end
    expect(Appointment.count + DayOff.count).to eq(8)
  end

  it 'gives it to the patient or to «занято», never to both', :aggregate_failures do
    5.times do |day|
      at = time + day.days
      expect(race(request(patients.first, at:), busy(from: at - 30.minutes))).to eq(1)
    end
    expect(Appointment.count + BusyTime.count).to eq(5)
  end
end
