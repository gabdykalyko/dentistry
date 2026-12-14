# frozen_string_literal: true

require 'rails_helper'

# The patient-first discovery surface: one city chosen in the header rather than
# filtered on every page, free times on the card itself, and two languages.
RSpec.describe 'Discovery', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'Клиника в центре', city: 'Алматы', address: 'ул. Абая 10',
      district: 'Бостандыкский район', phone: '+77030000070', email: 'smile@example.com', status: :approved
    )
  end

  let!(:membership) do
    user = User.create!(
      phone: '+77030000071', email: 'dentist@example.com', first_name: 'Айгуль', last_name: 'Сериковна',
      password: 'password123', password_confirmation: 'password123'
    )
    dentist = DentistProfile.create!(user:, status: :approved, years_of_experience: 8)
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  # Every weekday, so the card always has something to show whenever this runs.
  before { (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') } }

  describe 'the city' do
    it 'sends a listing without a city to the city being browsed' do
      get '/dentists'

      expect(response).to have_http_status(:found)
      expect(response).to redirect_to('/dentists/almaty')
    end

    it '404s a city nobody practises in rather than quietly showing another one' do
      get '/dentists/atlantida'

      expect(response).to have_http_status(:not_found)
    end

    it 'remembers the city so the next visit starts there' do
      Clinic.create!(
        name: 'Астана Дентал', description: 'x', city: 'Астана', address: 'ул. Кенесары 1',
        phone: '+77030000072', email: 'astana@example.com', status: :approved
      )

      get '/dentists/astana'
      get '/dentists'

      expect(response).to redirect_to('/dentists/astana')
    end

    it 'is not a filter on the listing any more' do
      get '/dentists/almaty'

      expect(response.body).not_to include('name="city_slug"')
    end
  end

  describe 'the header' do
    it 'carries the city, the language and a way in, and not a catalogue menu' do
      get '/'

      header = response.body[%r{<header.*?</header>}m]
      expect(header).to include('Алматы', 'RU', 'ҚАЗ', 'data-island="auth-menu"')
      expect(header).not_to include(I18n.t('footer.procedures'))
    end

    it 'keeps the catalogue links in the footer, where a crawler still follows them' do
      get '/'

      footer = response.body[%r{<footer.*?</footer>}m]
      expect(footer).to include('/dentists/almaty', '/clinics/almaty', '/procedures/almaty')
      expect(footer).to include(I18n.t('footer.for_clinics'))
    end
  end

  describe 'free times on the card' do
    it 'puts bookable half hours in the HTML, before any JavaScript runs' do
      get '/dentists/almaty'

      expect(response.body).to include('data-slot-at', 'data-slot-clinic-id', 'data-dentist-card')
    end

    it 'makes every slot a working link to the profile, so the page survives without JavaScript' do
      get '/dentists/almaty'

      href = response.body[/href="([^"]*\?at=[^"]*)"/, 1]
      expect(href).to be_present

      get CGI.unescapeHTML(href)
      expect(response).to have_http_status(:ok)
    end

    it 'mounts one booking dialog for the whole page rather than one per card' do
      get '/dentists/almaty'

      expect(response.body.scan('data-island="booking-dialog"').size).to eq(1)
    end
  end

  describe 'filters' do
    it 'hides them behind one control instead of spreading them across the page' do
      get '/dentists/almaty'

      expect(response.body).to include(I18n.t('filters.today_free'), I18n.t('filters.more'))
    end

    # Pinned to the morning: run this at half past six in the evening and the
    # clinic's 09:00–18:00 day is legitimately over, which is the filter working
    # rather than failing.
    it 'narrows the list to a day somebody is actually free on' do
      travel_to Time.zone.local(2026, 9, 7, 9, 0) do
        get '/dentists/almaty', params: { date: Date.current.to_fs(:iso8601) }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('data-dentist-card')
      end
    end

    it 'shows nobody on a day the dentist does not work' do
      WorkSchedule.delete_all
      WorkSchedule.create!(clinic_membership: membership, weekday: (Date.current + 3).wday, starts_at: '09:00', ends_at: '18:00')

      get '/dentists/almaty', params: { date: (Date.current + 1).to_fs(:iso8601) }

      expect(response.body).to include(I18n.t('dentists.index.empty_title'))
    end

    it 'ignores a date in the past instead of failing' do
      get '/dentists/almaty', params: { date: (Date.current - 5).to_fs(:iso8601) }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-dentist-card')
    end

    it 'ignores a date that is not a date' do
      get '/dentists/almaty', params: { date: 'вчера' }

      expect(response).to have_http_status(:ok)
    end
  end

  describe 'two languages' do
    it 'serves the same page in Kazakh under /kk' do
      get '/kk/dentists/almaty'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<html lang="kk"', I18n.t('filters.today_free', locale: :kk))
      expect(response.body).not_to include('translation missing')
    end

    it 'leaves the Russian addresses exactly where they were' do
      get '/dentists/almaty'

      expect(response.body).to include('<html lang="ru"')
    end

    it 'tells a crawler the two pages are the same page in two languages' do
      get '/dentists/almaty'

      expect(response.body).to include('hreflang="ru"', 'hreflang="kk"')
      expect(response.body).to include('href="http://www.example.com/kk/dentists/almaty"')
    end

    it 'keeps the language when following a link' do
      get '/kk/dentists/almaty'

      expect(response.body).to include('href="/kk/dentist/')
    end
  end
end
