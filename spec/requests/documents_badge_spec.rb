# frozen_string_literal: true

require 'rails_helper'

# "Документы проверены" appears only once a moderator has checked the diploma
# and the specialist certificate, and goes when the mark is taken off.
RSpec.describe 'Documents checked badge', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000701', email: 'badge@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000702', email: 'badge-dentist@example.com', first_name: 'Гульнар', last_name: 'Ким',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    profile
  end

  it 'is not shown before a moderator has checked the documents' do
    get '/dentists/almaty'

    expect(response.body).not_to include(I18n.t('dentists.documents.verified'))
  end

  it 'is shown on the card and, with what it means, on the profile' do
    dentist.update!(documents_verified_at: Time.current)

    get '/dentists/almaty'
    expect(response.body).to include(I18n.t('dentists.documents.verified'))

    get "/kk/dentist/#{dentist.id}"
    expect(response.body).to include(I18n.t('dentists.documents.verified', locale: :kk),
                                     I18n.t('dentists.documents.explained', locale: :kk))
  end

  it 'is set and taken off by the moderator action, which keeps who did it' do
    moderator = User.create!(phone: '+77030000703', first_name: 'Модератор', password: 'password123', password_confirmation: 'password123')
    action = Avo::Actions::VerifyDocuments.new

    action.handle(query: [dentist], fields: { decision: 'verify' }, current_user: moderator)
    expect(dentist.reload.documents_verified_by).to eq(moderator)

    action.handle(query: [dentist], fields: { decision: 'revoke' }, current_user: moderator)
    expect(dentist.reload).not_to be_documents_verified
  end
end
