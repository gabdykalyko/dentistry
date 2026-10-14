# frozen_string_literal: true

require 'rails_helper'

# The funnel's first two steps on the site: a list was shown, a free time was
# opened. Crawlers read every list many times a day and are not counted.
RSpec.describe 'Funnel events', type: :request do
  before do
    Clinic.create!(name: 'Дент', description: 'Клиника', city: 'Алматы', address: 'ул. Абая 1',
                   phone: '+77030000601', email: 'funnel@example.com', status: :approved)
  end

  it 'counts a search when a patient opens a list' do
    get '/dentists/almaty', params: { query: 'кариес' }

    event = AnalyticsEvent.find_by!(name: 'search')
    expect(event.source).to eq('web')
    expect(event.properties).to include('city' => 'almaty', 'with_query' => true, 'page' => 1)
    expect(event.properties.to_s).not_to include('кариес')
  end

  it 'does not count a crawler' do
    get '/dentists/almaty', headers: { 'User-Agent' => 'Mozilla/5.0 (compatible; YandexBot/3.0)' }

    expect(AnalyticsEvent.count).to eq(0)
  end

  it 'takes a slot opened from the site and from the app' do
    post '/events', params: { name: 'slot_opened' }, as: :json
    post '/events', params: { name: 'slot_opened' }, as: :json, headers: { 'X-Dentistry-Client' => 'mobile' }

    expect(response).to have_http_status(:no_content)
    expect(AnalyticsEvent.where(name: 'slot_opened').pluck(:source)).to contain_exactly('web', 'app')
  end

  it 'turns away an event a client has no business sending' do
    post '/events', params: { name: 'request_created' }, as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(AnalyticsEvent.count).to eq(0)
  end
end
