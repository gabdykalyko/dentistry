# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Appointments::Services::SlotFinder do
  let(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000050', email: 'slots@example.com', status: :approved
    )
  end
  let(:dentist) do
    user = User.create!(
      phone: '+77030000051', email: 'slots-dentist@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
  end
  let(:membership) do
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  # A date a week out, so "already passed" never interferes with these examples.
  let(:date) { Date.current + 7 }

  def add_schedule(starts_at:, ends_at:, weekday: date.wday)
    WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at:, ends_at:)
  end

  def book(time, status: :pending)
    Appointment.create!(
      dentist_profile: dentist, clinic:, requested_at: time, status:,
      guest_name: 'Гость', guest_phone: '+77015550001'
    )
  end

  def at(hour, minute = 0)
    Time.zone.local(date.year, date.month, date.day, hour, minute)
  end

  it 'has no slots without a schedule, which is what lets the form fall back' do
    finder = described_class.new(membership)

    expect(finder.schedule?).to be(false)
    expect(finder.slots_on(date)).to be_empty
  end

  it 'steps through working hours in half hours' do
    add_schedule(starts_at: '09:00', ends_at: '11:00')

    slots = described_class.new(membership).slots_on(date)

    expect(slots.map { |time| time.strftime('%H:%M') }).to eq(%w[09:00 09:30 10:00 10:30])
  end

  it 'stops before a slot that would run past closing' do
    add_schedule(starts_at: '09:00', ends_at: '10:20')

    slots = described_class.new(membership).slots_on(date)

    expect(slots.map { |time| time.strftime('%H:%M') }).to eq(%w[09:00 09:30])
  end

  it 'handles a split day as two stretches' do
    add_schedule(starts_at: '09:00', ends_at: '10:00')
    add_schedule(starts_at: '15:00', ends_at: '16:00')

    slots = described_class.new(membership).slots_on(date)

    expect(slots.map { |time| time.strftime('%H:%M') }).to eq(%w[09:00 09:30 15:00 15:30])
  end

  it 'offers nothing on a weekday the dentist does not work' do
    add_schedule(starts_at: '09:00', ends_at: '17:00', weekday: (date.wday + 1) % 7)

    expect(described_class.new(membership).slots_on(date)).to be_empty
  end

  it 'drops a slot that is already requested or confirmed' do
    add_schedule(starts_at: '09:00', ends_at: '10:30')
    book(at(9, 30))
    book(at(10), status: :confirmed)

    slots = described_class.new(membership).slots_on(date)

    expect(slots.map { |time| time.strftime('%H:%M') }).to eq(['09:00'])
  end

  it 'keeps a slot whose appointment was cancelled or rejected' do
    add_schedule(starts_at: '09:00', ends_at: '10:00')
    book(at(9), status: :cancelled)
    book(at(9, 30), status: :rejected)

    expect(described_class.new(membership).slots_on(date).size).to eq(2)
  end

  it 'never offers a time that has already passed today' do
    add_schedule(starts_at: '09:00', ends_at: '18:00', weekday: Date.current.wday)

    travel_to Time.zone.now.change(hour: 14, min: 15) do
      slots = described_class.new(membership).slots_on(Date.current)

      expect(slots.first.strftime('%H:%M')).to eq('14:30')
    end
  end

  it 'refuses dates outside the horizon' do
    add_schedule(starts_at: '09:00', ends_at: '17:00')
    finder = described_class.new(membership)

    expect(finder.slots_on(Date.current - 1)).to be_empty
    expect(finder.slots_on(Date.current + described_class::HORIZON_DAYS + 1)).to be_empty
  end

  it 'lists the next dates that actually have room' do
    add_schedule(starts_at: '09:00', ends_at: '10:00')

    dates = described_class.new(membership).dates_with_slots(limit: 3)

    expect(dates.size).to eq(3)
    expect(dates.map(&:wday).uniq).to eq([date.wday])
  end

  it 'answers whether one exact time is bookable' do
    add_schedule(starts_at: '09:00', ends_at: '10:00')
    finder = described_class.new(membership)

    expect(finder.available?(at(9, 30))).to be(true)
    expect(finder.available?(at(9, 45))).to be(false)
    expect(finder.available?(at(20))).to be(false)
  end
end
