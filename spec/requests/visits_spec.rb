# frozen_string_literal: true

require 'rails_helper'

# "Мои записи": a patient's upcoming visits behind the Telegram sign-in, with
# the way to call one off.
RSpec.describe 'Visits', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000110', email: 'visits@example.com', status: :approved
    )
  end
  let!(:dentist) do
    user = User.create!(
      phone: '+77030000111', email: 'visits-dentist@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 3)
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end

  let(:patient) { User.create!(first_name: 'Пациент', telegram_id: 777_101, password: 'password123') }
  let(:someone_else) { User.create!(first_name: 'Другой', telegram_id: 777_102, password: 'password123') }

  def book(patient: self.patient, status: :pending, at: 3.days.from_now)
    Appointment.create!(dentist_profile: dentist, clinic:, patient:, requested_at: at, status:)
  end

  it 'asks to sign in before showing anything' do
    book

    get '/visits'

    expect(response.body).to include('Войдите через Telegram', 'data-island="sign-in-button"')
    expect(response.body).not_to include('Отменить')
  end

  it 'keeps itself out of search results' do
    get '/visits'

    expect(response.body).to include('name="robots" content="noindex, nofollow"')
  end

  it 'shows the signed-in patient their visits' do
    visit = book
    login_as(patient)

    get '/visits'

    expect(response.body).to include('Врач', 'Smile City', 'Отменить')
    expect(response.body).to include(I18n.l(visit.requested_at.in_time_zone, format: :long))
  end

  it 'cancels a visit' do
    visit = book
    login_as(patient)

    delete "/visits/#{visit.id}"

    expect(visit.reload).to be_cancelled
    expect(visit.responded_at).to be_present
  end

  it 'refuses to cancel without signing in' do
    visit = book

    delete "/visits/#{visit.id}"

    expect(visit.reload).to be_pending
  end

  it "never touches somebody else's visit" do
    other = book(patient: someone_else)
    login_as(patient)

    delete "/visits/#{other.id}"

    expect(other.reload).to be_pending
  end

  it 'leaves out visits that have already happened or been closed' do
    book(at: 2.days.ago)
    book(status: :cancelled)
    book(status: :completed, at: 1.day.ago)
    login_as(patient)

    get '/visits'

    expect(response.body).to include('Предстоящих записей нет')
  end
end
