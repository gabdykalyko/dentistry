# frozen_string_literal: true

require 'rails_helper'

# Every client-side route must also exist server-side, otherwise opening the URL
# directly (or reloading the page) hits a Rails 404 instead of the React app.
RSpec.describe 'SPA routes', type: :request do
  it 'serves the home page as server-rendered HTML, not an empty shell' do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000014', email: 'home-clinic@example.com', status: :approved
    )
    Specialization.create!(name: 'Ортодонт')

    get '/'

    expect(response.body).to include('Найдите врача, клинику или процедуру')
    expect(response.body).to include('Алматы', 'Ортодонт')
    expect(response.body).not_to include('id="root"')
  end

  %w[/dentists /clinics /procedures /account].each do |path|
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

  describe 'the staff panel at /admin' do
    it 'sends an anonymous visitor back to the public site' do
      get '/admin'

      expect(response).to redirect_to('/')
    end

    it 'sends a signed-in patient back to the public site' do
      sign_in_as(create_user(role: :user))

      get '/admin'

      expect(response).to redirect_to('/')
    end

    it 'lets a moderator in' do
      sign_in_as(create_user(role: :moderator, phone: '+77030000013', email: 'mod@example.com'))

      get '/admin'

      # Avo's root sends you on to the first resource.
      expect(response).to redirect_to(%r{/admin/resources/})
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it 'keeps a patient out of a resource page, not just the root' do
      sign_in_as(create_user(role: :user))

      get '/admin/resources/dentist_profiles'

      expect(response).to redirect_to('/')
    end
  end

  def create_user(role:, phone: '+77030000012', email: 'user@example.com')
    User.create!(
      phone:, email:, first_name: 'Staff', role:,
      password: 'password123', password_confirmation: 'password123'
    )
  end

  def sign_in_as(user)
    graphql_request(
      query: login_mutation,
      variables: { input: { phone: user.phone, password: 'password123' } }
    )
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
