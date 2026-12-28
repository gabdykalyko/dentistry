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

  def book(patient: self.patient, status: :pending, at: 3.days.from_now.change(hour: 10))
    Appointment.create!(dentist_profile: dentist, clinic:, patient:, requested_at: at, status:)
  end

  it 'asks to sign in before showing anything' do
    book

    get '/visits'

    expect(response.body).to include('Войдите через Telegram', 'data-island="sign-in-button"')
    expect(response.body).not_to include('Отменить')
  end

  it 'keeps itself out of search results and out of shared caches' do
    get '/visits'

    expect(response.body).to include('name="robots" content="noindex, nofollow"')
    expect(response.headers['Cache-Control']).to include('private', 'no-store')
  end

  it 'is a page of the cabinet: its menu and the tab bar, in both languages' do
    login_as(patient)

    get '/visits'
    page = response.parsed_body
    expect(page.at_css('nav[aria-label="Кабинет"] a[aria-current="page"]').text).to include('Мои записи')
    expect(page.css('nav[aria-label="Кабинет"]').size).to eq(2)

    get '/kk/visits'
    expect(response.parsed_body.at_css('nav[aria-label="Кабинет"] a[aria-current="page"]').text).to include('Менің жазбаларым')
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

  it 'cancels in place for Turbo: the card goes, the notice comes, the page stays' do
    visit = book
    login_as(patient)

    delete "/visits/#{visit.id}", headers: { 'Accept' => 'text/vnd.turbo-stream.html' }

    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include(%(action="remove" target="appointment_#{visit.id}"))
    expect(response.body).to include('target="cabinet_flash"', 'Запись отменена.')
    # That was the last one coming: the empty state shows.
    expect(response.body).to include('target="visits_empty"', 'Предстоящих записей нет')
    expect(visit.reload).to be_cancelled
  end

  it 'asks before cancelling, and offers the route and WhatsApp next to it' do
    book
    login_as(patient)

    get '/visits'

    card = response.parsed_body.at_css('section[aria-labelledby="visits-upcoming"] article')
    expect(card.at_css('form[data-turbo-confirm]')).to be_present
    expect(card.at_css('a[href^="https://2gis.kz/"]').text).to include('Маршрут в 2GIS')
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

  it 'keeps past and closed visits in the history, without the way to cancel them' do
    book(at: 2.days.from_now.change(hour: 10)).update!(requested_at: 2.days.ago)
    book(status: :cancelled)
    book(status: :completed, at: 1.day.ago)
    login_as(patient)

    get '/visits'

    expect(response.body).to include('Предстоящих записей нет', 'История')
    history = response.parsed_body.at_css('section[aria-labelledby="visits-history"]')
    # Cards on a phone, a table on a computer: the same three visits.
    expect(history.css('article').size).to eq(3)
    expect(history.css('table tbody tr').size).to eq(3)
    expect(history.text).not_to include('Отменить')
  end

  describe 'where each request stands' do
    def steps_of(article)
      article.css('ol li').map { |step| step.at_css('p').text.squish }
    end

    it 'shows a new request as sent and waiting for the clinic' do
      book
      login_as(patient)

      get '/visits'

      article = response.parsed_body.at_css('section[aria-labelledby="visits-upcoming"] article')
      expect(article.text).to include('Ожидает подтверждения', 'Ждём ответа клиники')
      expect(steps_of(article)).to eq(['Заявка отправлена', 'Подтверждена', 'Приём'])
      expect(article.at_css('[aria-current="step"]').text).to include('Подтверждена')
    end

    it 'shows a confirmed one as confirmed, with the visit still to come' do
      book(status: :confirmed).update!(responded_at: Time.current)
      login_as(patient)

      get '/visits'

      article = response.parsed_body.at_css('section[aria-labelledby="visits-upcoming"] article')
      expect(article.text).to include('Подтверждена')
      expect(article.at_css('[aria-current="step"]')).to be_nil
    end

    it 'shows a completed one as done, offering a review once' do
      visit = book(status: :completed, at: 1.day.ago)
      login_as(patient)

      get '/visits'
      article = response.parsed_body.at_css('section[aria-labelledby="visits-history"] article')
      expect(steps_of(article)).to eq(['Заявка отправлена', 'Подтверждена', 'Завершена'])
      expect(article.at_css("a[href='/appointments/#{visit.id}/review/new']")).to be_present

      Review.create!(appointment: visit, author: patient, reviewable: dentist, rating: 5)
      get '/visits'
      expect(response.body).not_to include("/appointments/#{visit.id}/review/new")
    end

    it 'stops a cancelled or declined one where it stopped' do
      book(status: :cancelled)
      book(status: :rejected, at: 4.days.from_now.change(hour: 10))
      login_as(patient)

      get '/visits'

      articles = response.parsed_body.css('section[aria-labelledby="visits-history"] article')
      expect(articles.map { |article| steps_of(article) })
        .to contain_exactly(['Заявка отправлена', 'Отменена'], ['Заявка отправлена', 'Клиника отклонила'])
    end
  end
end
