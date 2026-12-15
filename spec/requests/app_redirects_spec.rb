# frozen_string_literal: true

require 'rails_helper'

# /app was the Expo app's web build. Each of its screens is a page of the site
# now, and every old address moves there for good: one example per row of
# AppRedirectsController::ROUTES, then what is common to all of them.
RSpec.describe 'Old /app addresses', type: :request do
  {
    '/app' => '/account',
    '/app/' => '/account',
    '/app/profile' => '/account',
    '/app/login' => '/account',
    '/app/visits' => '/visits',
    '/app/inbox' => '/account/inbox',
    '/app/request/5b0c7e2a-1f3d-4a8e-9c6b-0d2e4f6a8b1c' => '/account/inbox/5b0c7e2a-1f3d-4a8e-9c6b-0d2e4f6a8b1c',
    '/app/doctor' => '/account/doctor',
    '/app/schedule' => '/account/schedule',
    '/app/clinics' => '/account/clinics',
    '/app/clinics/new' => '/account/clinics/new',
    '/app/clinics/c-1' => '/account/clinics/c-1',
    '/app/cases/new' => '/account/cases/new',
    '/app/dentist/d-1' => '/dentist/d-1',
    '/app/book?dentistId=d-1&clinicId=c-1&at=2026-12-20T10%3A00%3A00%2B05%3A00&dentistName=X&clinicName=Y' =>
      '/dentist/d-1?at=2026-12-20T10%3A00%3A00%2B05%3A00&clinic_id=c-1',
    '/app/review?appointmentId=a-1&dentistName=X&clinicName=Y' => '/appointments/a-1/review/new'
  }.each do |old, new|
    it "moves #{old} to #{new}" do
      get old

      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to("http://www.example.com#{new}")
    end
  end

  it 'opens the cabinet for an address it does not know, or an odd id' do
    ['/app/settings', '/app/request', '/app/request/a/b', '/app/dentist/%3Cscript%3E', '/app/book'].each do |old|
      get old

      expect(response).to redirect_to('http://www.example.com/account'), old
    end
  end

  it 'keeps the language under /kk, from ?lang= or the cookie the build left' do
    get '/app/inbox?lang=kk'
    expect(response).to redirect_to('http://www.example.com/kk/account/inbox')

    cookies[:app_locale] = 'kk'
    get '/app/visits'
    expect(response).to redirect_to('http://www.example.com/kk/visits')

    get '/app/visits?lang=ru'
    expect(response).to redirect_to('http://www.example.com/visits')
  end

  it 'keeps the rest of the query' do
    get '/app/visits?utm_source=telegram&lang=ru'

    expect(response).to redirect_to('http://www.example.com/visits?utm_source=telegram')
  end

  it 'lands on pages that exist' do
    get '/app/clinics/new'
    follow_redirect!

    expect(response).to have_http_status(:ok)
  end
end
