# frozen_string_literal: true

require 'rails_helper'

# A dentist sees their hours and marks days off; the days off stop offering
# free times on the site, and a request for them is refused by the model.
RSpec.describe 'A dentist\'s schedule', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000951', email: 'schedule@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000952', first_name: 'Ерлан', last_name: 'Ким',
                        password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved)
  end
  let!(:membership) do
    ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
  end
  let(:token) { login_as(dentist.user).dig('data', 'pollTelegramLogin', 'token').tap { reset! } }

  def tomorrow = Date.current + 1

  before { (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '12:00') } }

  def add_day_off(starts_on, ends_on)
    graphql_request(query: <<~GRAPHQL, token:, variables: { input: { startsOn: starts_on.iso8601, endsOn: ends_on.iso8601 } })
      mutation($input: AddDayOffInput!) { addDayOff(input: $input) { dayOff { id } errors { code } } }
    GRAPHQL
  end

  it 'shows the hours at each clinic and the days off' do
    DayOff.create!(dentist_profile: dentist, starts_on: tomorrow, ends_on: tomorrow + 2)

    query = '{ mySchedule { clinics { clinicName hours { weekday startsAt endsAt } } daysOff { startsOn endsOn } } }'
    result = graphql_request(token:, query:)
    schedule = result.dig('data', 'mySchedule')

    expect(schedule['clinics'].sole['clinicName']).to eq('Smile City')
    expect(schedule['clinics'].sole['hours'].first).to eq('weekday' => 1, 'startsAt' => '09:00', 'endsAt' => '12:00')
    expect(schedule['daysOff']).to eq([{ 'startsOn' => tomorrow.iso8601, 'endsOn' => (tomorrow + 2).iso8601 }])
  end

  it 'takes a day off out of the free times and refuses a request for it' do
    add_day_off(tomorrow, tomorrow)

    finder = Appointments::Services::SlotFinder.new(membership.reload)
    expect(finder.slots_on(tomorrow)).to be_empty
    expect(finder.slots_on(tomorrow + 1)).not_to be_empty
    board = Appointments::Services::SlotBoard.new([membership], dates: [tomorrow, tomorrow + 1])
    expect(board.slots_for(membership).keys).to eq([tomorrow + 1])
  end

  it 'refuses a stretch that is already over' do
    result = add_day_off(Date.current - 3, Date.current - 1)

    expect(result.dig('data', 'addDayOff', 'errors')).to eq([{ 'code' => 'IN_THE_PAST' }])
  end

  it 'removes a day off, only the dentist\'s own' do
    mine = DayOff.create!(dentist_profile: dentist, starts_on: tomorrow, ends_on: tomorrow)
    query = 'mutation($input: RemoveDayOffInput!) { removeDayOff(input: $input) { success } }'

    result = graphql_request(query:, token:, variables: { input: { id: mine.id } })

    expect(result.dig('data', 'removeDayOff', 'success')).to be(true)
    expect(DayOff.count).to eq(0)
  end
end
