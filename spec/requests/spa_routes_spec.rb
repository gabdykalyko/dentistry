# frozen_string_literal: true

require 'rails_helper'

# Every client-side route must also exist server-side, otherwise opening the URL
# directly (or reloading the page) hits a Rails 404 instead of the React app.
RSpec.describe 'SPA routes', type: :request do
  %w[/ /dentists /clinics /procedures /account /admin/moderation].each do |path|
    it "serves the React app at #{path}" do
      get path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('id="root"')
    end
  end

  it 'serves the React app for a dentist profile URL' do
    get '/dentists/00000000-0000-0000-0000-000000000000'

    expect(response).to have_http_status(:ok)
  end

  it 'serves the React app for a clinic profile URL' do
    get '/clinics/00000000-0000-0000-0000-000000000000'

    expect(response).to have_http_status(:ok)
  end
end
