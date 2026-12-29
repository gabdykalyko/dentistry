# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Appointments::Services::SlotBoard do
  def build_clinic(name:, phone:)
    Clinic.create!(
      name:, description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone:, email: "#{phone}@example.com", status: :approved
    )
  end

  def build_membership(clinic:, phone:)
    user = User.create!(
      phone:, email: "#{phone}@example.com", first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    dentist = DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  def add_schedule(membership, weekday:, starts_at: '09:00', ends_at: '12:00')
    WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at:, ends_at:)
  end

  def build_memberships(count)
    (0...count).map do |index|
      membership = build_membership(clinic:, phone: format('+7703000%04d', 200 + index))
      add_schedule(membership, weekday: date.wday)
      membership.tap { |m| m.work_schedules.load }
    end
  end

  def count_queries(&block)
    queries = 0
    counter = ->(_name, _start, _finish, _id, payload) { queries += 1 unless payload[:name] == 'SCHEMA' }

    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &block)
    queries
  end

  let(:clinic) { build_clinic(name: 'Smile City', phone: '+77030000060') }
  # A week from now, so nothing here is affected by the time of day the suite runs.
  let(:date) { Date.current + 7 }

  it 'returns the free half hours of a membership, day by day' do
    membership = build_membership(clinic:, phone: '+77030000061')
    add_schedule(membership, weekday: date.wday, starts_at: '09:00', ends_at: '10:30')

    board = described_class.new([membership], dates: [date])

    expect(board.slots_for(membership)[date].map { |time| time.strftime('%H:%M') })
      .to eq(%w[09:00 09:30 10:00])
  end

  it 'leaves out a half hour somebody has already booked' do
    membership = build_membership(clinic:, phone: '+77030000062')
    add_schedule(membership, weekday: date.wday, starts_at: '09:00', ends_at: '10:30')
    Appointment.create!(
      dentist_profile: membership.dentist_profile, clinic:, status: :pending,
      requested_at: Time.zone.local(date.year, date.month, date.day, 9, 30),
      guest_name: 'Гость', guest_phone: '+77015550001'
    )

    board = described_class.new([membership], dates: [date])

    expect(board.slots_for(membership)[date].map { |time| time.strftime('%H:%M') })
      .to eq(%w[09:00 10:00])
  end

  it 'says nothing for a membership with no schedule rather than inventing hours' do
    membership = build_membership(clinic:, phone: '+77030000063')

    board = described_class.new([membership], dates: [date])

    expect(board.any_slots?(membership)).to be(false)
    expect(board.slots_for(membership)).to eq({})
  end

  # The whole reason this class exists: a listing page must not ask the database
  # once per dentist per day. Visits, «занято» and days off: three queries here,
  # and the same three for a hundred.
  it 'asks the database a fixed number of times however many dentists there are' do
    memberships = build_memberships(5)

    queries = count_queries do
      board = described_class.new(memberships, days: 7)
      memberships.each { |membership| board.slots_for(membership) }
    end

    expect(queries).to eq(3)
  end

  it 'names the dentists with something free, for the "coming in on" filter' do
    free = build_membership(clinic:, phone: '+77030000064')
    add_schedule(free, weekday: date.wday)
    busy = build_membership(clinic:, phone: '+77030000065')

    board = described_class.new([free, busy], dates: [date])

    expect(board.dentist_profile_ids_with_slots).to eq([free.dentist_profile_id])
  end
end
