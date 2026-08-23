# frozen_string_literal: true

require 'rails_helper'

# Every client-side route must also exist server-side, otherwise opening the URL
# directly (or reloading the page) hits a Rails 404 instead of the React app.
RSpec.describe 'SPA routes', type: :request do
  %w[/ /dentists /clinics /procedures /account /admin/moderation].each do |path|
    it "serves the React app at #{path}" do
      get path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('id="root"')
    end
  end

  it 'serves the React app for a dentist profile URL' do
    get "/dentist/#{SecureRandom.uuid}"

    expect(response).to have_http_status(:not_found)
  end

  it 'serves an existing dentist profile URL' do
    dentist = create_approved_dentist

    get "/dentist/#{dentist.id}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="root"')
  end

  it 'serves an existing clinic profile URL' do
    clinic = create_approved_clinic

    get "/clinic/#{clinic.id}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="root"')
  end

  def create_approved_clinic
    Clinic.create!(
      name: 'Smile City', description: 'Friendly clinic', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000010', email: 'clinic@example.com', status: :approved
    )
  end

  def create_approved_dentist
    user = User.create!(
      phone: '+77030000011', email: 'dentist@example.com', first_name: 'Aruzhan', last_name: 'Saparova',
      password: 'password123', password_confirmation: 'password123'
    )
    DentistProfile.create!(user:, status: :approved, years_of_experience: 5)
  end
end
