# frozen_string_literal: true

require 'rails_helper'

# A guest could book and then had no way to call it off, because there is no
# account to log into. Proving the phone again — the same proof booking
# required — opens their upcoming visits.
RSpec.describe 'Guest visits', type: :request do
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

  let(:guest_phone) { '+77015551111' }

  def book(phone: guest_phone, status: :pending, at: 3.days.from_now)
    Appointment.create!(
      dentist_profile: dentist, clinic:, guest_name: 'Гость', guest_phone: phone,
      requested_at: at, status:
    )
  end

  def prove_phone(phone: guest_phone, code: '123456')
    allow(PhoneVerification).to receive(:generate_code).and_return(code)
    post '/visits/code', params: { phone: }
    post '/visits', params: { code: }
  end

  it 'asks for a phone before showing anything' do
    book

    get '/visits'

    expect(response.body).to include('Получить код')
    expect(response.body).not_to include('Отменить')
  end

  it 'keeps itself out of search results' do
    get '/visits'

    expect(response.body).to include('name="robots" content="noindex, nofollow"')
  end

  it 'shows the visits once the phone is proved' do
    visit = book
    prove_phone

    get '/visits'

    expect(response.body).to include('Врач', 'Smile City', 'Отменить')
    expect(response.body).to include(I18n.l(visit.requested_at.in_time_zone, format: :long))
  end

  it 'refuses a wrong code' do
    book
    allow(PhoneVerification).to receive(:generate_code).and_return('123456')
    post '/visits/code', params: { phone: guest_phone }
    post '/visits', params: { code: '000000' }

    follow_redirect!

    expect(response.body).to include('Неверный код')
    expect(response.body).not_to include('Отменить')
  end

  it 'cancels a visit and frees the slot' do
    visit = book
    prove_phone

    delete "/visits/#{visit.id}"

    expect(visit.reload).to be_cancelled
    expect(visit.responded_at).to be_present
  end

  it 'refuses to cancel without a proved phone' do
    visit = book

    delete "/visits/#{visit.id}"

    expect(visit.reload).to be_pending
  end

  it 'never touches a visit booked on another phone' do
    other = book(phone: '+77015552222')
    prove_phone

    delete "/visits/#{other.id}"

    expect(other.reload).to be_pending
  end

  it 'leaves out visits that have already happened or been closed' do
    book(at: 2.days.ago)
    book(status: :cancelled)
    book(status: :completed, at: 1.day.ago)
    prove_phone

    get '/visits'

    expect(response.body).to include('Предстоящих записей нет')
  end

  it 'forgets the phone after the window closes' do
    book
    prove_phone

    travel VisitsController::SESSION_TTL + 1.minute do
      get '/visits'

      expect(response.body).to include('Получить код')
      expect(response.body).not_to include('Отменить')
    end
  end

  it 'inherits the code rate limit' do
    Auth::Services::PhoneVerifier::MAX_PER_PHONE.times { post '/visits/code', params: { phone: guest_phone } }

    post '/visits/code', params: { phone: guest_phone }
    follow_redirect!

    expect(response.body).to include('Слишком много запросов кода')
  end
end
