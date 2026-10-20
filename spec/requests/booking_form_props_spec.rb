# frozen_string_literal: true

require 'rails_helper'

# The profile's booking form is a React island fed by data-props. A guest has
# no name or phone, and a null there once took the whole form down (a default
# parameter catches undefined, not null): leave the keys out instead.
RSpec.describe 'Booking form props', type: :request do
  it 'gives a guest no null props' do
    clinic = Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
                            phone: '+77030001401', email: 'props@example.com', status: :approved)
    user = User.create!(phone: '+77030001402', first_name: 'Врач', password: 'password123',
                        password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)

    get "/dentist/#{profile.id}"

    props = JSON.parse(response.parsed_body.at_css('[data-island="booking-form"]')['data-props'])
    expect(props.values).not_to include(nil)
    expect(props).to include('dentistProfileId' => profile.id, 'signedIn' => false)
  end
end
