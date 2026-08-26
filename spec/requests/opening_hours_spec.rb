# frozen_string_literal: true

require 'rails_helper'

# "Can I walk in right now" is the first thing anyone asks a clinic card, and
# the hours are wall-clock: nine in the morning where the clinic stands.
RSpec.describe 'Opening hours', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Часовая клиника', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
      phone: '+77030000090', email: 'hours@example.com', status: :approved
    )
  end

  def add_hours(weekday:, opens_at:, closes_at:)
    OpeningHour.create!(clinic:, weekday:, opens_at:, closes_at:)
  end

  # A fixed Wednesday afternoon, so "now" never drifts between runs.
  def on_wednesday_at(hour, minute = 0, &)
    travel_to(Time.zone.local(2026, 9, 2, hour, minute), &)
  end

  it 'says nothing at all when the clinic has not filled its hours in' do
    expect(clinic.opening_status).to be_nil

    get '/clinics/almaty'

    expect(response.body).not_to include('Открыто до', 'Закрыто')
  end

  it 'says how late it is open today' do
    on_wednesday_at(13) do
      add_hours(weekday: 3, opens_at: '09:00', closes_at: '20:00')

      expect(clinic.reload.opening_status).to include(open: true, until: '20:00')

      get '/clinics/almaty'
      expect(response.body).to include('Открыто до 20:00')
    end
  end

  it 'calls a day that never closes round the clock' do
    on_wednesday_at(3) do
      add_hours(weekday: 3, opens_at: '00:00', closes_at: '23:59')

      get '/clinics/almaty'

      expect(response.body).to include('Круглосуточно')
    end
  end

  it 'says when it opens next if it is closed now' do
    on_wednesday_at(21) do
      add_hours(weekday: 3, opens_at: '09:00', closes_at: '20:00')
      add_hours(weekday: 4, opens_at: '10:00', closes_at: '18:00')

      get '/clinics/almaty'

      expect(response.body).to include('Закрыто', 'откроется чт в 10:00')
    end
  end

  it 'looks into next week when the rest of this one is closed' do
    on_wednesday_at(21) do
      add_hours(weekday: 1, opens_at: '09:00', closes_at: '18:00')

      status = clinic.reload.opening_status

      expect(status).to include(open: false, next_day: 'пн', next_time: '09:00')
    end
  end

  it 'handles a lunch break as two stretches' do
    on_wednesday_at(13, 30) do
      add_hours(weekday: 3, opens_at: '09:00', closes_at: '13:00')
      add_hours(weekday: 3, opens_at: '14:00', closes_at: '18:00')

      expect(clinic.reload.opening_status).to include(open: false, next_time: '14:00')
    end
  end

  it 'filters the list down to clinics open right now' do
    closed = Clinic.create!(
      name: 'Закрытая', description: 'x', city: 'Алматы', address: 'ул. Абая 2',
      phone: '+77030000091', email: 'closed@example.com', status: :approved
    )
    on_wednesday_at(13) do
      add_hours(weekday: 3, opens_at: '09:00', closes_at: '20:00')
      OpeningHour.create!(clinic: closed, weekday: 3, opens_at: '19:00', closes_at: '21:00')

      get '/clinics/almaty', params: { open_now: '1' }

      expect(response.body).to include('Часовая клиника')
      expect(response.body).not_to include('Закрытая')
    end
  end

  it 'shows the whole week on the profile' do
    add_hours(weekday: 1, opens_at: '09:00', closes_at: '18:00')

    get "/clinic/#{clinic.id}"

    expect(response.body).to include('Часы работы', '09:00–18:00')
    expect(response.body).to include('закрыто')
  end

  it 'refuses hours that close before they open' do
    expect { add_hours(weekday: 1, opens_at: '18:00', closes_at: '09:00') }
      .to raise_error(ActiveRecord::RecordInvalid)
  end
end
