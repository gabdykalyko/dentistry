# frozen_string_literal: true

require 'rails_helper'

# A clinic registering itself (or its admin editing it) can leave a WhatsApp
# number; a bad one comes back as a stable code the clients translate.
RSpec.describe 'Clinic WhatsApp over GraphQL', type: :request do
  let(:owner) { User.create!(first_name: 'Админ', password: 'password123') }

  let(:create_mutation) do
    <<~GRAPHQL
      mutation CreateClinic($input: CreateClinicInput!) {
        createClinic(input: $input) { clinic { id whatsapp } errors { code field } }
      }
    GRAPHQL
  end

  let(:update_mutation) do
    <<~GRAPHQL
      mutation UpdateClinic($input: UpdateClinicInput!) {
        updateClinic(input: $input) { clinic { id whatsapp } errors { code field } }
      }
    GRAPHQL
  end

  let(:clinic_input) do
    { name: 'Smile Point', city: 'Алматы', address: 'Абая 10', phone: '+77010000002', email: 'smile@example.com' }
  end

  it 'stores the number a clinic registers with, normalised' do
    login_as(owner)
    result = graphql_request(query: create_mutation, variables: { input: clinic_input.merge(whatsapp: '8 (701) 111-22-33') })

    expect(result.dig('data', 'createClinic', 'errors')).to eq([])
    expect(result.dig('data', 'createClinic', 'clinic', 'whatsapp')).to eq('+77011112233')
  end

  it 'answers INVALID_WHATSAPP for a number that is not one' do
    login_as(owner)
    result = graphql_request(query: create_mutation, variables: { input: clinic_input.merge(whatsapp: '555') })

    expect(result.dig('data', 'createClinic', 'errors')).to eq([{ 'code' => 'INVALID_WHATSAPP', 'field' => 'whatsapp' }])
    expect(Clinic.count).to eq(0)
  end

  it 'keeps the number when an edit leaves it out, and clears it when sent empty' do
    login_as(owner)
    id = graphql_request(query: create_mutation, variables: { input: clinic_input.merge(whatsapp: '+77011112233') })
         .dig('data', 'createClinic', 'clinic', 'id')

    graphql_request(query: update_mutation, variables: { input: clinic_input.merge(id:, name: 'Smile Point 2') })
    expect(Clinic.find(id).whatsapp).to eq('+77011112233')

    graphql_request(query: update_mutation, variables: { input: clinic_input.merge(id:, whatsapp: '') })
    expect(Clinic.find(id).whatsapp).to be_nil
  end

  it "does not let someone else change a clinic's number" do
    clinic = Clinic.create!(clinic_input.merge(status: :approved, whatsapp: '+77011112233'))
    login_as(owner)

    result = graphql_request(query: update_mutation, variables: { input: clinic_input.merge(id: clinic.id, whatsapp: '+77010000000') })

    expect(result.dig('data', 'updateClinic', 'errors', 0, 'code')).to eq('CLINIC_ACCESS_DENIED')
    expect(clinic.reload.whatsapp).to eq('+77011112233')
  end
end
