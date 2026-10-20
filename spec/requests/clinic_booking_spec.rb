# frozen_string_literal: true

require 'rails_helper'

# A clinic's page lists its dentists with the price of a visit and their next
# free times, which book through the same dialog as the list.
RSpec.describe 'Booking from a clinic page', type: :request do
  it "shows each dentist's next free times and the booking dialog" do
    clinic = Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030001601',
                            email: 'clinic-booking@example.com', status: :approved)
    user = User.create!(phone: '+77030001602', first_name: 'Айгуль', last_name: 'Тест', password: 'password123',
                        password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active, consultation_price: 9000,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '00:00', ends_at: '23:30') }

    get "/clinic/#{clinic.id}"

    page = response.parsed_body
    expect(page.css('a[data-slot-at]').size).to be_between(1, 3)
    expect(page.css('a[data-slot-at]').first['data-slot-dentist-id']).to eq(profile.id)
    expect(page.text).to include('Ближайшее время', 'Приём: 9 000')
    expect(page.at_css('[data-island="booking-dialog"]')).to be_present
  end
end
