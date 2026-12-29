# frozen_string_literal: true

require 'rails_helper'

# Invitations and moderation used to be silent; the bot says them now, in the
# language each person uses the site in.
RSpec.describe 'Messages about invitations and moderation', type: :request do
  include ActiveJob::TestHelper

  let(:sent) { [] }
  let(:owner) { User.create!(first_name: 'Ольга', telegram_id: 820_001, password: 'password123') }
  let(:doctor) { User.create!(first_name: 'Ерлан', telegram_id: 820_002, locale: 'kk', password: 'password123') }

  before do
    User.create!(first_name: 'Модератор', telegram_id: 820_009, role: :moderator, password: 'password123')
    allow(Auth::Services::TelegramBot).to receive(:configured?).and_return(true)
    allow(Auth::Services::TelegramBot).to receive(:send_message) { |chat_id:, text:, **| sent << [chat_id, text] }
  end

  def clinic(status: :approved)
    Clinic.create!(name: 'Дента <1>', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030000302',
                   email: 'n@example.com', status:).tap do |record|
      ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner)
    end
  end

  def to(chat_id) = sent.select { |id, _| id == chat_id }.map(&:last)

  it 'tells the doctor about a clinic invitation, in Kazakh for a Kazakh reader' do
    profile = DentistProfile.create!(user: doctor, status: :approved)
    team = clinic

    perform_enqueued_jobs { Clinics::Services::ClinicMembershipsManager.new.invite(clinic: team, dentist_profile: profile) }

    expect(to(820_002)).to contain_exactly(a_string_including('шақырады', '/kk/account/doctor', 'Дента &lt;1&gt;'))
  end

  it 'tells the moderators about a new clinic and a new dentist' do
    perform_enqueued_jobs do
      clinic(status: :pending)
      DentistProfile.create!(user: doctor, status: :pending)
    end

    expect(to(820_009)).to contain_exactly(a_string_including('новая клиника'), a_string_including('профиль врача'))
  end

  it 'tells the moderators about a new report' do
    profile = DentistProfile.create!(user: doctor, status: :approved)
    dentist_case = DentistCase.create!(dentist_profile: profile, title: 'Имплант', status: :approved)
    sent.clear

    perform_enqueued_jobs { CaseReport.new(dentist_case:, reason: 'identifiable').file! }

    expect(to(820_009)).to contain_exactly(a_string_including('жалоба на работу'))
  end

  it 'tells the clinic and the doctor what was decided' do
    pending_clinic = clinic(status: :pending)
    profile = DentistProfile.create!(user: doctor, status: :pending)
    sent.clear

    perform_enqueued_jobs do
      pending_clinic.update!(status: :approved)
      profile.update!(status: :rejected)
    end

    expect(to(820_001)).to contain_exactly(a_string_including('одобрена'))
    expect(to(820_002)).to contain_exactly(a_string_including('тексеруден өтпеді'))
  end

  describe 'the language of the bot' do
    it 'follows the page the sign-in started from' do
      allow(Auth::Services::TelegramBot).to receive(:username).and_return('bot')
      token = SecureRandom.alphanumeric(32)
      post '/graphql', params: { query: start_telegram_login_mutation,
                                 variables: { input: { token:, secret: SecureRandom.alphanumeric(43) } }.to_json },
                       headers: { 'X-Locale' => 'kk', 'X-Dentistry-Client' => 'test' }

      from = { 'id' => 820_100, 'first_name' => 'Айгерім' }
      Auth::Services::TelegramUpdate.new(
        { 'message' => { 'chat' => { 'id' => 820_100, 'type' => 'private' }, 'from' => from, 'text' => "/start login_#{token}" } }
      ).call
      allow(Auth::Services::TelegramBot).to receive(:call)
      Auth::Services::TelegramUpdate.new(
        { 'callback_query' => { 'id' => '1', 'data' => "ok:#{token}:#{TelegramLogin.find_by!(token:).code}", 'from' => from,
                                'message' => { 'message_id' => 1, 'chat' => { 'id' => 820_100 } } } }
      ).call

      expect(to(820_100).first).to include('StomDoc-қа кіру')
      expect(User.find_by!(telegram_id: 820_100).locale).to eq('kk')
    end

    it 'follows the cabinet pages the person reads' do
      login_as(owner)

      get '/kk/account'

      expect(owner.reload.locale).to eq('kk')
    end
  end
end
