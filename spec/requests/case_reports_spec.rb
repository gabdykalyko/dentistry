# frozen_string_literal: true

require 'rails_helper'

# Anyone can report a published case. A report about the patient's privacy
# takes the case down at once; anything else waits for a moderator.
RSpec.describe 'Reporting a case', type: :request do
  let!(:dentist) do
    user = User.create!(phone: '+77030000601', email: 'reported@example.com', first_name: 'Ерлан', last_name: 'Ахметов',
                        password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved)
  end
  let!(:dentist_case) { DentistCase.create!(dentist_profile: dentist, title: 'Виниры', status: :approved) }

  def report(reason, comment: nil, case_id: dentist_case.id)
    post "/cases/#{case_id}/report", params: { case_report: { reason:, comment: } }
  end

  it 'offers the report link under every published case' do
    get "/dentist/#{dentist.id}"

    expect(response.body).to include(%(href="/cases/#{dentist_case.id}/report/new"), I18n.t('case_reports.link'))
  end

  it 'takes the case off the site at once when the patient can be recognised' do
    report('identifiable')

    expect(response.body).to include(I18n.t('case_reports.thanks.hidden'))
    expect(dentist_case.reload).to be_pending
    expect(dentist_case.reports.sole).to be_open
  end

  it 'leaves the case up for anything else, until a moderator decides' do
    report('misleading')

    expect(response.body).to include(I18n.t('case_reports.thanks.queued'))
    expect(dentist_case.reload).to be_approved
  end

  it 'needs an account from nobody, but records it when there is one' do
    user = User.create!(phone: '+77030000602', first_name: 'Пациент', password: 'password123', password_confirmation: 'password123')
    login_as(user)

    report('no_consent')

    expect(dentist_case.reports.sole.reporter).to eq(user)
  end

  it 'asks for details when the reason is "other"' do
    report('other')

    expect(response).to have_http_status(:unprocessable_content)
    expect(dentist_case.reports).to be_empty
  end

  it 'refuses a reason that is not on the list instead of failing' do
    report('dislike')

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'does not take reports on a case that is not published' do
    hidden = DentistCase.create!(dentist_profile: dentist, title: 'Скрыта', status: :pending)

    report('identifiable', case_id: hidden.id)

    expect(response).to have_http_status(:not_found)
  end
end
