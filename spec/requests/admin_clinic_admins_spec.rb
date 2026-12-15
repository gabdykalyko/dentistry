# frozen_string_literal: true

require 'rails_helper'

# Staff see who runs a clinic in the panel: the role, and for a removed admin
# who removed them.
RSpec.describe 'Admin: clinic admins', type: :request do
  it 'lists them with their role and status in Russian' do
    staff = User.create!(first_name: 'Админ', role: :admin, telegram_id: 740_001, password: 'password123')
    owner = User.create!(first_name: 'Владелец', telegram_id: 740_002, password: 'password123')
    clinic = Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000740', email: 'avo@example.com')
    seat = ClinicAdmin.create!(clinic:, user: owner, role: :owner, status: :removed, removed_by: staff, removed_at: Time.current)
    login_as(staff)

    get '/admin/resources/clinic_admins'
    expect(response.body).to include('Владелец', 'Убран')

    get "/admin/resources/clinic_admins/#{seat.id}"
    expect(response).to have_http_status(:ok)
  end
end
