# frozen_string_literal: true

require 'rails_helper'

# What the header and the cabinet offer each role. Everyone signs in as a
# patient; a doctor, a clinic's admin or both get their own way in, and the
# way to become one is «Врачам и клиникам» (the footer, and the header for a
# guest), not a block in a patient's cabinet.
# rubocop:disable-next RSpec/MultipleMemoizedHelpers, RSpec/MultipleExpectations -- one role per example: everything its header and menu show
RSpec.describe 'Navigation by role', type: :request do
  def person(name, telegram_id, role: :user)
    User.create!(first_name: name, last_name: 'Тестов', telegram_id:, password: 'password123', role:)
  end

  let(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000730', email: 'nav@example.com',
                   status: :approved)
  end
  let(:patient) { person('Пациент', 730_001) }
  let(:doctor) { person('Врач', 730_002).tap { |user| DentistProfile.create!(user:, status: :approved) } }
  let(:clinic_admin) { person('Админ', 730_003).tap { |user| ClinicAdmin.create!(clinic:, user:, role: :owner, status: :active) } }
  let(:both) do
    person('Оба', 730_004).tap do |user|
      DentistProfile.create!(user:, status: :approved)
      ClinicAdmin.create!(clinic:, user:, role: :admin, status: :active)
    end
  end
  let(:moderator) { person('Модератор', 730_005, role: :moderator) }

  def header = response.parsed_body.at_css('header')
  def header_links = header.css('a').map { |link| link['href'] }
  def menu = response.parsed_body.at_css("nav[aria-label='Кабинет']")

  it 'gives a guest the catalogue, «Войти» and a small «Врачам и клиникам» beside it' do
    get '/'

    expect(header_links).to include('/dentists/almaty', '/clinics/almaty', '/for-clinics')
    expect(header.at_css('nav').css('a').pluck('href')).not_to include('/for-clinics')
    expect(header.text).to include('Врачам и клиникам')
    expect(header.at_css('[data-island="auth-menu"]')).to be_present
    expect(response.parsed_body.at_css('footer').css('a').pluck('href')).to include('/for-clinics')

    get '/kk'
    expect(response.parsed_body.at_css('header').text).to include('Дәрігерлер мен клиникаларға')
  end

  # A guest on a phone has no tab bar: the header is the only menu in reach.
  it 'keeps the catalogues and the journal in the header at every width' do
    get '/'

    menu = header.at_css('nav[aria-label="Разделы"]')
    expect(menu['class'].split).not_to include('hidden')
    expect(menu.css('a').pluck('href')).to eq(%w[/dentists/almaty /clinics/almaty /procedures/almaty /journal])
  end

  it 'gives a patient their cabinet and nothing about professionals but the footer' do
    login_as(patient)

    get '/account'

    expect(header_links).to include('/account')
    expect(header_links).not_to include('/for-clinics', '/account/doctor', '/account/clinics', '/admin')
    expect(menu.css('a').pluck('href')).to contain_exactly('/visits', '/account')
    expect(response.parsed_body.at_css('footer').css('a').pluck('href')).to include('/for-clinics')
  end

  it 'gives a doctor «Кабинет врача», their clinics without settings and a line to register their own' do
    ClinicMembership.create!(clinic:, dentist_profile: doctor.dentist_profile, status: :active)
    login_as(doctor)

    get '/account/doctor'

    expect(header.text).to include('Кабинет врача')
    expect(header_links).to include('/account/doctor')
    expect(header_links).not_to include('/account/clinics', '/for-clinics')
    expect(menu.css('a').pluck('href')).not_to include('/account/clinics')
    page = response.parsed_body
    expect(page.at_css('#doctor-clinics').parent.text).to include('Smile City', 'Работаете в своей клинике?')
    expect(page.at_css("a[href='/account/clinics/#{clinic.id}']")).to be_nil
    expect(page.at_css("a[href='/account/clinics/new']")).to be_present
  end

  it 'shows a doctor the clinic’s invitation to answer' do
    ClinicMembership.create!(clinic:, dentist_profile: doctor.dentist_profile, status: :pending_dentist)
    login_as(doctor)

    get '/kk/account/doctor'

    expect(response.body).to include('Сізді командаға шақырады', 'Өз клиникаңызда жұмыс істейсіз бе?')
    expect(response.parsed_body.css("form[action$='/account/memberships/#{ClinicMembership.last.id}']").size).to eq(2)
  end

  it 'gives a clinic admin the «Клиника» section' do
    login_as(clinic_admin)

    get '/account'

    expect(header.text).to include('Клиника')
    expect(header_links).to include('/account/calendar')
    expect(header_links).not_to include('/account/doctor')
    expect(menu.text).to include('Клиника', 'Календарь', 'Мои клиники', 'Заявки')
  end

  it 'gives someone who is both a doctor and a clinic admin both, and no «register your clinic» line' do
    login_as(both)

    get '/account/doctor'

    expect(header_links).to include('/account/doctor', '/account/calendar')
    expect(menu.text).to include('Врач', 'Мой день', 'Клиника', 'Календарь', 'Мои клиники', 'Расписание')
    expect(response.body).not_to include('Работаете в своей клинике?')
  end

  it 'gives staff «Админка»' do
    login_as(moderator)

    get '/'

    expect(header_links).to include('/admin')
  end

  describe '«Врачам и клиникам»' do
    it 'offers both ways in, through sign-in for a guest' do
      get '/for-clinics'

      page = response.parsed_body
      expect(page.at_css('h1').text).to be_present
      expect(page.at_css("a[data-cta='doctor']")['href']).to eq('/account/doctor')
      expect(page.at_css("a[data-cta='clinic']")['href']).to eq('/account/clinics/new')
      expect(page.text).to include('Создать профиль врача', 'Зарегистрировать клинику', 'Вход через Telegram')

      get '/account/doctor'
      expect(response.body).to include('data-island="sign-in-button"')

      get '/kk/for-clinics'
      expect(response.parsed_body.at_css("a[data-cta='doctor']")['href']).to eq('/kk/account/doctor')
      expect(response.body).to include('Дәрігер профилін ашу', 'Клиниканы тіркеу')
    end

    it 'sends a doctor and a clinic admin to what they already have' do
      login_as(both)

      get '/for-clinics'

      expect(response.body).to include('Открыть кабинет врача')
      expect(response.parsed_body.at_css("a[data-cta='clinic']")['href']).to eq('/account/clinics')
    end
  end
end
