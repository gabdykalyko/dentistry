# frozen_string_literal: true

require 'rails_helper'

# Two kinds of page live side by side while the public surface moves to the
# server: pages Rails renders as HTML (which must contain their content, not an
# empty shell) and pages React still renders (which must contain the shell).
RSpec.describe 'Page rendering', type: :request do
  describe 'rendered by Rails' do
    let!(:clinic) do
      Clinic.create!(
        name: 'Smile City', description: 'Дружелюбная клиника', city: 'Алматы', address: 'ул. Абая 10',
        phone: '+77030000014', email: 'server-clinic@example.com', status: :approved
      )
    end
    let!(:specialization) { Specialization.create!(name: 'Ортодонт') }
    let!(:dentist) do
      user = User.create!(
        phone: '+77030000011', email: 'server-dentist@example.com', first_name: 'Aruzhan', last_name: 'Saparova',
        password: 'password123', password_confirmation: 'password123'
      )
      profile = DentistProfile.create!(
        user:, status: :approved, years_of_experience: 9, bio: 'Ставит брекеты',
        specializations: [specialization]
      )
      ClinicMembership.create!(
        clinic:, dentist_profile: profile, status: :active,
        confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
      )
      profile
    end

    it 'puts the home page content in the HTML' do
      get '/'

      expect(response.body).to include(I18n.t('home.problems.heading'))
      expect(response.body).to include('Алматы', 'Ортодонт')
      expect(response.body).not_to include('id="root"')
    end

    it 'puts the dentist list in the HTML' do
      get '/dentists/almaty'

      expect(response.body).to include('Aruzhan Saparova', 'Smile City', 'Ортодонт')
      expect(response.body).not_to include('id="root"')
    end

    it 'filters the list by city and specialization from the path' do
      get '/dentists/almaty/ortodont'

      expect(response.body).to include('Aruzhan Saparova')
      expect(response.body).to include('Ортодонт в Алматы')
    end

    it 'shows an empty state rather than a stale list' do
      get '/dentists/almaty', params: { query: 'нетакогоникогда' }

      expect(response.body).to include('Ничего не нашлось')
      expect(response.body).not_to include('Aruzhan Saparova')
    end

    it 'puts the dentist profile in the HTML, with the booking form as an island' do
      get "/dentist/#{dentist.id}"

      expect(response.body).to include('Aruzhan Saparova', 'Ставит брекеты', 'Smile City')
      expect(response.body).to include('data-island="booking-form"')
    end

    it '404s on a dentist who is not approved' do
      pending_dentist = DentistProfile.create!(
        user: User.create!(
          phone: '+77030000015', email: 'pending@example.com', first_name: 'Скрытый',
          password: 'password123', password_confirmation: 'password123'
        ),
        status: :pending
      )

      get "/dentist/#{pending_dentist.id}"

      expect(response).to have_http_status(:not_found)
    end

    it 'redirects a city submitted as a query parameter to its own address' do
      get '/dentists', params: { city_slug: 'almaty', query: 'брекеты' }

      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to('/dentists/almaty?query=%D0%B1%D1%80%D0%B5%D0%BA%D0%B5%D1%82%D1%8B')
    end
  end

  describe 'the clinic and procedure pages' do
    let!(:clinic) do
      Clinic.create!(
        name: 'Dental Loft', description: 'Клиника у метро', city: 'Алматы', address: 'ул. Сатпаева 5',
        phone: '+77030000016', email: 'loft@example.com', status: :approved
      )
    end
    let!(:service) { Service.create!(name: 'Установка импланта', category: 'Имплантология') }

    it 'puts the clinic list in the HTML' do
      get '/clinics/almaty'

      expect(response.body).to include('Dental Loft', 'ул. Сатпаева 5')
      expect(response.body).not_to include('id="root"')
    end

    it 'puts the clinic profile, its services and prices in the HTML' do
      ClinicService.create!(clinic:, service:, price_from: 150_000, price_to: 300_000)

      get "/clinic/#{clinic.id}"

      expect(response.body).to include('Dental Loft', 'Установка импланта', '150 000 ₸')
    end

    it 'lists procedures by category' do
      get '/procedures/almaty'

      expect(response.body).to include('Имплантология', 'Установка импланта')
      expect(response.body).not_to include('id="root"')
    end

    it 'renders a procedure landing page with the dentists who do it and their prices' do
      ClinicService.create!(clinic:, service:, price_from: 150_000)
      user = User.create!(phone: '+77030000017', email: 'loft-dentist@example.com', first_name: 'Dana', last_name: 'Bek',
                          password: 'password123', password_confirmation: 'password123')
      ClinicMembership.create!(clinic:, dentist_profile: DentistProfile.create!(user:, status: :approved), status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)

      get '/procedures/almaty/ustanovka-implanta'

      expect(response.body).to include('Установка импланта в Алматы')
      expect(response.body).to include('Dana Bek', 'Dental Loft', '150 000 ₸')
    end

    it '404s on a procedure nobody offers under a city that does not exist' do
      get '/procedures/atlantida/ustanovka-implanta'

      expect(response).to have_http_status(:not_found)
    end
  end

  # The React account area is gone; the cabinet is the app (ADR 0001). An old
  # link lands on the same screen at /app, in the language it came in, signed
  # in or not (the app asks a stranger to sign in, then opens it).
  describe 'the old account address' do
    it 'opens the profile in the app' do
      get '/account'
      expect(response).to redirect_to('/app/profile')
    end

    it 'keeps the tab it pointed at' do
      { 'doctor' => '/app/doctor', 'clinic' => '/app/clinics', 'patient' => '/app/visits',
        'overview' => '/app/profile' }.each do |tab, screen|
        get "/account?tab=#{tab}"
        expect(response).to redirect_to(screen)
      end
    end

    it 'keeps Kazakh' do
      get '/kk/account?tab=doctor'
      expect(response).to redirect_to('/app/doctor?lang=kk')
    end

    it 'is not where the header sends a signed-in person: «Кабинет» opens the app' do
      login_as(User.create!(first_name: 'Дана', last_name: 'Кабинетова', phone: '+77030009902',
                            password: 'password123', password_confirmation: 'password123'))
      get '/dentists/almaty'
      expect(response.body).to include('href="/app/profile"')

      get '/kk/dentists/almaty'
      expect(response.body).to include('href="/app/profile?lang=kk"')
    end

    it 'takes a signed-in person there too' do
      login_as(User.create!(first_name: 'Дана', last_name: 'Кабинетова', phone: '+77030009901',
                            password: 'password123', password_confirmation: 'password123'))
      get '/account?tab=clinic'
      expect(response).to redirect_to('/app/clinics')
    end
  end

  describe 'the staff panel at /admin' do
    it 'sends an anonymous visitor back to the public site' do
      get '/admin'

      expect(response).to redirect_to('/')
    end

    it 'sends a signed-in patient back to the public site' do
      sign_in_as(create_staff(role: :user))

      get '/admin'

      expect(response).to redirect_to('/')
    end

    it 'lets a moderator in' do
      sign_in_as(create_staff(role: :moderator, phone: '+77030000013', email: 'mod@example.com'))

      get '/admin'

      # The panel opens on what is waiting for a decision.
      expect(response).to redirect_to('/admin/queue')
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Ждёт решения')
    end

    it 'keeps a patient out of a resource page, not just the root' do
      sign_in_as(create_staff(role: :user))

      get '/admin/resources/dentist_profiles'

      expect(response).to redirect_to('/')
    end
  end

  def create_staff(role:, phone: '+77030000012', email: 'user@example.com')
    User.create!(
      phone:, email:, first_name: 'Staff', role:,
      password: 'password123', password_confirmation: 'password123'
    )
  end

  def sign_in_as(user)
    login_as(user)
  end
end
