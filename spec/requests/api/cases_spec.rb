# frozen_string_literal: true

require 'rails_helper'

# The app uploads a case as multipart with its Bearer token. The same rules as
# the web form apply, because both go through CaseSubmission.
RSpec.describe 'Uploading a case from the app', type: :request do
  let!(:user) do
    User.create!(phone: '+77030000901', first_name: 'Мадина', last_name: 'Ким',
                 password: 'password123', password_confirmation: 'password123')
  end
  let!(:dentist) { DentistProfile.create!(user:, status: :approved) }
  let(:token) { login_as(user).dig('data', 'pollTelegramLogin', 'token').tap { reset! } }

  def upload(consent: 'true', rows: { '0' => %w[before front], '1' => %w[after front] }, bearer: token, locale: 'ru')
    photos = rows.transform_values { |(stage, view)| { stage:, view:, image: photo_upload } }
    post '/api/cases', params: { case: { title: 'Виниры', visits_count: 2 }, consent:, photos:, locale: },
                       headers: bearer ? { 'Authorization' => "Bearer #{bearer}" } : {}
  end

  it 'creates the case for moderation, with cleaned photos, and answers its status' do
    upload

    expect(response).to have_http_status(:created)
    expect(response.parsed_body['status']).to eq('pending')
    photo = dentist.dentist_cases.sole.photos.first
    expect(photo.image.blob.download).not_to include(CasePhotoFixtures::CAMERA)
  end

  it 'answers the same refusals as the web form, in the app\'s language' do
    upload(consent: 'false', locale: 'kk')

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body['errors'].join).to include('расталуы керек')
  end

  it 'does not take a browser session for the token' do
    login_as(user) # the dentist's cookie session, as a page on another site would ride on

    expect { upload(bearer: nil) }.not_to change(DentistCase, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  it 'turns away a revoked token' do
    bearer = token
    graphql_request(query: 'mutation { logoutUser(input: {}) { success } }', token: bearer)
    reset!

    upload(bearer:)
    expect(response).to have_http_status(:unauthorized)
  end

  it 'turns away a request with no token, and a signed-in patient' do
    upload(bearer: nil)
    expect(response).to have_http_status(:unauthorized)

    patient = User.create!(phone: '+77030000902', first_name: 'Пациент', password: 'password123', password_confirmation: 'password123')
    upload(bearer: login_as(patient).dig('data', 'pollTelegramLogin', 'token').tap { reset! })
    expect(response).to have_http_status(:forbidden)
  end
end
