# frozen_string_literal: true

require 'rails_helper'

# "Свободно сегодня" on the home page: dentists with a free time today, or
# tomorrow when today has nothing left, with times that book like the list's.
RSpec.describe 'Home page free times', type: :request do
  def dentist_with_hours(starts_at:, ends_at:)
    clinic = Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030001501',
                            email: 'free-now@example.com', status: :approved)
    user = User.create!(phone: '+77030001502', first_name: 'Айгуль', last_name: 'Тест', password: 'password123',
                        password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at:, ends_at:) }
  end

  it 'shows a dentist with free time and times that open the booking dialog' do
    dentist_with_hours(starts_at: '00:00', ends_at: '23:30')

    get '/'

    free = response.parsed_body.at_css('[aria-labelledby="free-now"]')
    expect(free.text).to include('Айгуль Тест')
    expect(free.css('a[data-slot-at]').size).to be_between(1, 4)
    expect(response.body).to include('data-island="booking-dialog"')
  end

  it 'is not there when nobody has a free time' do
    get '/'

    expect(response.parsed_body.at_css('[aria-labelledby="free-now"]')).to be_nil
  end
end
