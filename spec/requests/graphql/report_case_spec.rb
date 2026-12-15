# frozen_string_literal: true

require 'rails_helper'

# Reporting a published case from the app. Same rules as the site's form: a
# privacy reason hides the case at once. The app's way in needs an account and
# allows a few reports an hour.
RSpec.describe 'reportCase', type: :request do
  let!(:dentist) do
    user = User.create!(phone: '+77030000971', first_name: 'Ерлан', password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved)
  end
  let!(:dentist_case) { DentistCase.create!(dentist_profile: dentist, title: 'Виниры', status: :approved) }
  let(:patient) { User.create!(first_name: 'Айгерим', password: 'password123') }

  def report(reason, comment: nil, case_id: dentist_case.id)
    graphql_request(query: <<~GRAPHQL, variables: { input: { caseId: case_id, reason:, comment: } })
      mutation($input: ReportCaseInput!) {
        reportCase(input: $input) { success errors { code field } }
      }
    GRAPHQL
  end

  it 'needs an account' do
    result = report('misleading')

    expect(result.dig('errors', 0, 'extensions', 'code')).to eq('UNAUTHENTICATED')
    expect(CaseReport.count).to eq(0)
  end

  it 'takes the case down at once when the patient can be recognised' do
    login_as(patient)

    expect(report('identifiable').dig('data', 'reportCase')).to eq('success' => true, 'errors' => [])
    expect(dentist_case.reload).to be_pending
    expect(dentist_case.reports.sole).to have_attributes(reporter: patient, reason: 'identifiable')
  end

  it 'leaves the case up for anything else' do
    login_as(patient)
    report('misleading')

    expect(dentist_case.reload).to be_approved
    expect(dentist_case.reports.sole).to be_open
  end

  it 'needs a comment for "other", and refuses an unknown reason' do
    login_as(patient)

    expect(report('other').dig('data', 'reportCase', 'errors')).to eq([{ 'code' => 'VALIDATION_ERROR', 'field' => 'comment' }])
    expect(report('nonsense').dig('data', 'reportCase', 'errors').pluck('field')).to eq(['reason'])
    expect(CaseReport.count).to eq(0)
  end

  it 'answers CASE_NOT_FOUND for a case that is not published' do
    login_as(patient)
    dentist_case.update!(status: :pending)

    expect(report('misleading').dig('data', 'reportCase', 'errors')).to eq([{ 'code' => 'CASE_NOT_FOUND', 'field' => nil }])
  end

  it 'allows a few reports an hour per account' do
    login_as(patient)
    5.times { report('misleading') }

    expect(report('identifiable').dig('data', 'reportCase', 'errors').sole['code']).to eq('TOO_MANY_REPORTS')
    expect(dentist_case.reload).to be_approved
  end
end
