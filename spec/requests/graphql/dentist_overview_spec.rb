# frozen_string_literal: true

require 'rails_helper'

# What the app shows a dentist about themselves: rating, tags, recent reviews,
# the documents badge and their own cases with moderation status.
RSpec.describe 'A dentist\'s overview', type: :request do
  let!(:dentist) do
    user = User.create!(phone: '+77030000971', first_name: 'Алия', last_name: 'Сейт',
                        password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved, documents_verified_at: Time.current)
  end
  let(:query) do
    '{ myDentistOverview { fullName documentsVerified tagCounts { tag count } cases { title status } } }'
  end

  it 'includes the dentist\'s cases with their status, which the public never sees' do
    DentistCase.create!(dentist_profile: dentist, title: 'На проверке', status: :pending)
    DentistCase.create!(dentist_profile: dentist, title: 'Отклонена', status: :rejected)
    token = login_as(dentist.user).dig('data', 'pollTelegramLogin', 'token').tap { reset! }

    overview = graphql_request(query:, token:).dig('data', 'myDentistOverview')

    expect(overview).to include('fullName' => 'Алия Сейт', 'documentsVerified' => true, 'tagCounts' => [])
    expect(overview['cases']).to contain_exactly({ 'title' => 'На проверке', 'status' => 'pending' },
                                                 { 'title' => 'Отклонена', 'status' => 'rejected' })
  end

  it 'is empty for someone who is not a dentist' do
    patient = User.create!(phone: '+77030000972', first_name: 'П', password: 'password123', password_confirmation: 'password123')
    token = login_as(patient).dig('data', 'pollTelegramLogin', 'token').tap { reset! }

    expect(graphql_request(query:, token:).dig('data', 'myDentistOverview')).to be_nil
  end
end
