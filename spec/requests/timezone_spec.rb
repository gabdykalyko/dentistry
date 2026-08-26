# frozen_string_literal: true

require 'rails_helper'

# The product is Kazakh, so every time anyone sees is Almaty time. Two separate
# rules make that work, and both are easy to lose in a config edit.
RSpec.describe 'Time handling', type: :request do # rubocop:disable RSpec/DescribeClass
  it 'runs in Almaty time' do
    expect(Time.zone.name).to eq('Asia/Almaty')
  end

  it 'still stores timestamps as UTC' do
    expect(ActiveRecord.default_timezone).to eq(:utc)
  end

  it 'reads a wall-clock time back exactly as it was written' do
    clinic = Clinic.create!(
      name: 'Часовая', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
      phone: '+77030000080', email: 'tz@example.com', status: :approved
    )
    user = User.create!(
      phone: '+77030000081', email: 'tz-dentist@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    membership = ClinicMembership.create!(
      clinic:, dentist_profile: DentistProfile.create!(user:, status: :approved), status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )

    schedule = WorkSchedule.create!(clinic_membership: membership, weekday: 1,
                                    starts_at: '09:00', ends_at: '17:00')

    expect(schedule.reload.to_range_s).to eq('09:00–17:00')
  end

  it 'builds a slot at the local hour it says' do
    time = Time.zone.local(2026, 9, 1, 9, 0)

    expect(time.strftime('%H:%M %z')).to eq('09:00 +0500')
    expect(time.utc.hour).to eq(4)
  end
end
