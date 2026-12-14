# frozen_string_literal: true

require 'rails_helper'

# The staff panel opens on "Ждёт решения": everything waiting for a person, with
# a link to each record and to the whole list already filtered. What is not
# waiting must not be there, or the page stops meaning "your work".
RSpec.describe 'Admin queue', type: :request do
  let(:moderator) do
    User.create!(phone: '+77030000501', email: 'queue-mod@example.com', first_name: 'Мод', role: :moderator,
                 password: 'password123', password_confirmation: 'password123')
  end

  def dentist(first_name, phone:, status:)
    user = User.create!(phone:, email: "#{phone.delete('+')}@example.com", first_name:, last_name: 'Тест',
                        password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status:, years_of_experience: 3, submitted_at: 1.day.ago)
  end

  before do
    login_as(moderator)
  end

  it 'lists what is pending, links to it, and leaves out what is decided' do
    waiting = dentist('Ждущий', phone: '+77030000502', status: :pending)
    dentist('Одобренный', phone: '+77030000503', status: :approved)
    Clinic.create!(name: 'Новая клиника', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
                   phone: '+77030000504', email: 'queue-clinic@example.com', status: :pending, submitted_at: 1.day.ago)

    get '/admin/queue'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Врачи на проверке · 1', 'Ждущий Тест', 'Клиники на проверке · 1', 'Новая клиника')
    expect(response.body).to include("/admin/resources/dentist_profiles/#{waiting.id}")
    expect(response.body).not_to include('Одобренный Тест')
  end

  it 'links "Весь список" to the list filtered to what is pending' do
    dentist('Ждущий', phone: '+77030000502', status: :pending)
    dentist('Одобренный', phone: '+77030000503', status: :approved)

    get '/admin/queue'
    list = response.parsed_body.css('a').find { |link| link.text.include?('Весь список') }['href']
    get list

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Ждущий Тест')
    expect(response.body).not_to include('Одобренный Тест')
  end

  it 'says when nothing is waiting' do
    get '/admin/queue'

    expect(response.body).to include('Сейчас ничего не ждёт.')
  end

  it "shows the week's funnel, split by site and app" do
    2.times { AnalyticsEvent.track(:search, source: 'web') }
    AnalyticsEvent.track(:search, source: 'app')
    AnalyticsEvent.track(:code_sent, channel: 'telegram')

    get '/admin/queue'

    rows = response.parsed_body.css('table tr').map { |row| row.css('td').map { |cell| cell.text.strip } }
    expect(rows).to include(['Нашли список врачей', '3', 'сайт 2', 'приложение 1'],
                            ['Получили код', '1', 'сайт —', 'приложение —'])
  end

  it 'waits for a check on a procedure guide until its review date is set' do
    Service.create!(name: 'Лечение кариеса', category: 'Терапия', guide_about_ru: 'Текст.')
    Service.create!(name: 'Удаление зуба', category: 'Хирургия', guide_about_ru: 'Текст.', guide_reviewed_at: 1.day.ago)
    Service.create!(name: 'Отбеливание', category: 'Эстетика')

    get '/admin/queue'

    expect(response.body).to include('Гиды процедур ждут проверки · 1', 'Лечение кариеса')
    expect(response.body).not_to include('Удаление зуба', 'Отбеливание')
  end
end
