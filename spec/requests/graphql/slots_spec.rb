# frozen_string_literal: true

require 'rails_helper'

# The booking form asks for these before it lets anyone pick a time, so a guest
# has to be able to read them without an account.
RSpec.describe 'GraphQL available slots', type: :request do
  let(:query) do
    <<~GRAPHQL
      query GetAvailableSlots($dentistProfileId: ID!, $clinicId: ID!) {
        availableSlots(dentistProfileId: $dentistProfileId, clinicId: $clinicId) {
          date
          times
        }
      }
    GRAPHQL
  end

  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000060', email: 'gql-slots@example.com', status: :approved
    )
  end
  let!(:dentist) do
    user = User.create!(
      phone: '+77030000061', email: 'gql-slots-dentist@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    DentistProfile.create!(user:, status: :approved, years_of_experience: 4)
  end
  let!(:membership) do
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  def ask
    graphql_request(query:, variables: { dentistProfileId: dentist.id, clinicId: clinic.id })
      .dig('data', 'availableSlots')
  end

  it 'returns nothing when the dentist has no schedule at this clinic' do
    expect(ask).to eq([])
  end

  it 'returns days with their free times to an anonymous visitor' do
    (0..6).each do |weekday|
      WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '11:00')
    end

    days = ask

    expect(days).to be_present
    expect(days.first['times'].size).to be_between(1, 4)
    expect(Time.zone.parse(days.first['times'].first)).to be > Time.current
  end

  it 'leaves out a time somebody already took' do
    tomorrow = Date.current + 1
    WorkSchedule.create!(clinic_membership: membership, weekday: tomorrow.wday, starts_at: '09:00', ends_at: '10:00')
    taken = Time.zone.local(tomorrow.year, tomorrow.month, tomorrow.day, 9, 0)
    Appointment.create!(dentist_profile: dentist, clinic:, requested_at: taken, status: :pending,
                        guest_name: 'Гость', guest_phone: '+77015550009')

    day = ask.find { |entry| entry['date'] == tomorrow.to_s }

    expect(day['times'].map { |time| Time.zone.parse(time).strftime('%H:%M') }).to eq(['09:30'])
  end

  it 'says nothing about a membership that is not active' do
    WorkSchedule.create!(clinic_membership: membership, weekday: (Date.current + 1).wday,
                         starts_at: '09:00', ends_at: '17:00')
    membership.update!(status: :pending_clinic)

    expect(ask).to eq([])
  end
end
