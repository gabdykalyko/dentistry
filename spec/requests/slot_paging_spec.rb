# frozen_string_literal: true

require 'rails_helper'

# A listing card's free times page through the month: the arrows and the date
# field fetch the strip from another day, and a list filtered to a date starts
# its cards on that date.
RSpec.describe 'Paging a card through the month', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030000801',
                   email: 'paging@example.com', status: :approved)
  end
  let!(:membership) do
    user = User.create!(phone: '+77030000802', first_name: 'Врач', last_name: 'Тест', password: 'password123',
                        password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    membership
  end

  def days_shown
    response.parsed_body.css('[data-slot-strip] a[data-slot-at]').map { |link| Time.zone.parse(link['data-slot-at']).to_date }.uniq
  end

  it 'gives four days from the day asked for, every one bookable' do
    from = Date.current + 20

    get "/slots/#{membership.id}", params: { from: from.iso8601 }

    expect(response).to have_http_status(:ok)
    expect(days_shown).to eq((from...(from + 4)).to_a)
    expect(response.parsed_body.at_css('[data-slot-strip]')['data-url']).to eq("/slots/#{membership.id}")
  end

  it 'never goes past the horizon or before today' do
    get "/slots/#{membership.id}", params: { from: (Date.current + 365).iso8601 }
    expect(days_shown.max).to be <= Date.current + Appointments::Services::SlotFinder::HORIZON_DAYS

    # The window starts today even when today's hours are over (the spec may
    # run in the evening), so read the column heads, not the free times.
    get "/slots/#{membership.id}", params: { from: '2020-01-01' }
    first_column = response.parsed_body.at_css('[data-slot-strip] .grid > div p').text
    expect(first_column).to include(I18n.t('dates.today', locale: :ru))
  end

  it 'shows four times a day and keeps the rest for "Показать ещё"' do
    get "/slots/#{membership.id}", params: { from: (Date.current + 2).iso8601 }

    first_day = response.parsed_body.css('[data-slot-strip] .grid > div').first
    expect(first_day.css('a[data-slot-at]:not([hidden])').size).to eq(4)
    expect(first_day.css('a[data-slot-extra]').size).to be_positive
    # On a phone, two of those four wait behind "Показать ещё" as well.
    expect(first_day.css('a[data-slot-phone-extra]').size).to eq(2)
  end

  it 'is not there for a dentist who is not public' do
    membership.dentist_profile.update!(status: :pending)

    get "/slots/#{membership.id}"

    expect(response).to have_http_status(:not_found)
  end

  it 'starts the cards on the date a list is filtered to' do
    date = Date.current + 9

    get '/dentists/almaty', params: { date: date.iso8601 }

    card_days = response.parsed_body.css('[data-slot-card] a[data-slot-at]').map { |link| Time.zone.parse(link['data-slot-at']).to_date }
    expect(card_days.uniq).to eq([date])
  end
end
