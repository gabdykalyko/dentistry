# frozen_string_literal: true

require 'rails_helper'

# The app's search: cards with the same rules as the site's lists, in a fixed
# number of queries per page.
RSpec.describe 'dentistCards', type: :request do
  let!(:service) { Service.create!(name: 'Лечение кариеса', category: 'Терапия') }
  let!(:cheap) { clinic('Эконом Дент', '+77030000981') }
  let!(:dear) { clinic('Премиум Дент', '+77030000982') }

  def clinic(name, phone)
    Clinic.create!(name:, description: 'x', city: 'Алматы', address: "#{name}, ул. Абая 1",
                   phone:, email: "#{phone.delete('+')}@example.com", status: :approved)
  end

  def dentist(first_name, phone, at:)
    user = User.create!(phone:, first_name:, last_name: 'Тест', password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved,
                                     specializations: [Specialization.find_or_create_by!(name: 'Терапевт')])
    membership = ClinicMembership.create!(clinic: at, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    profile
  end

  def search(**arguments)
    graphql_request(query: <<~GRAPHQL, variables: { citySlug: 'almaty', **arguments })
      query($citySlug: String!, $serviceSlug: String, $sort: String) {
        dentistCards(citySlug: $citySlug, serviceSlug: $serviceSlug, sort: $sort) {
          totalCount
          cards { fullName priceFrom casesCount clinic { name } slots { date times } }
        }
      }
    GRAPHQL
  end

  before do
    ClinicService.create!(clinic: cheap, service:, price_from: 8_000)
    ClinicService.create!(clinic: dear, service:, price_from: 25_000)
  end

  it 'prices a procedure at the dentist\'s clinic, sorts by it, and shows free times there' do
    aigul = dentist('Айгуль', '+77030000983', at: dear)
    dentist('Болат', '+77030000984', at: cheap)
    DentistCase.create!(dentist_profile: aigul, title: 'Работа', status: :approved)

    cards = search(serviceSlug: 'lechenie-kariesa', sort: 'price').dig('data', 'dentistCards', 'cards')

    expect(cards.map { |card| [card['fullName'], card['priceFrom'], card['clinic']['name']] })
      .to eq([['Болат Тест', 8000.0, 'Эконом Дент'], ['Айгуль Тест', 25_000.0, 'Премиум Дент']])
    expect(cards.last['casesCount']).to eq(1)
    expect(cards.first['slots']).not_to be_empty
  end

  it 'costs the same number of queries for two dentists as for six' do
    2.times { |index| dentist("Врач#{index}", "+7703000099#{index}", at: cheap) }
    count = lambda do
      queries = 0
      callback = ->(*, payload) { queries += 1 unless payload[:name] == 'SCHEMA' || payload[:cached] }
      ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') { search(serviceSlug: 'lechenie-kariesa') }
      queries
    end
    count.call

    with_two = count.call
    4.times { |index| dentist("Ещё#{index}", "+7703000098#{index + 5}", at: dear) }

    expect(count.call).to eq(with_two)
  end
end
