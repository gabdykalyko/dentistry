# frozen_string_literal: true

require 'rails_helper'

# The dentist list costs a fixed number of queries per page, however many
# dentists are on it: the cards come from one Listing and the free times from
# SlotBoard. A per-dentist query that sneaks in (a missing includes, SlotFinder
# inside the loop) shows up here as a count that grows with the page.
RSpec.describe 'Dentist listing query count', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Дент', description: 'Клиника', city: 'Алматы', address: 'ул. Абая 1',
                   phone: '+77030000301', email: 'dent301@example.com', status: :approved)
  end

  def dentist(index)
    phone = format('+7703000%04d', 310 + index)
    user = User.create!(phone:, email: "#{phone.delete('+')}@example.com", first_name: "Врач#{index}", last_name: 'Тест',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
  end

  def queries_for(&request)
    request.call # warm up caches and the route
    count = 0
    callback = ->(*, payload) { count += 1 unless payload[:name] == 'SCHEMA' || payload[:cached] }
    ActiveSupport::Notifications.subscribed(callback, 'sql.active_record', &request)
    count
  end

  before { 2.times { |index| dentist(index) } }

  it 'costs the same on the site for two dentists as for six' do
    page = -> { get '/dentists/almaty' }
    with_two = queries_for(&page)
    (2...6).each { |index| dentist(index) }

    expect(queries_for(&page)).to eq(with_two)
    expect(response.body).to include('Врач5 Тест')
  end

  it "costs the same in the app's search for two dentists as for six" do
    search = lambda do
      post '/graphql', params: { query: '{ dentistCards(citySlug: "almaty") { cards { id fullName slots { times } } } }' },
                       as: :json
    end
    with_two = queries_for(&search)
    (2...6).each { |index| dentist(index) }

    expect(queries_for(&search)).to eq(with_two)
    expect(response.parsed_body.dig('data', 'dentistCards', 'cards').size).to eq(6)
  end
end
