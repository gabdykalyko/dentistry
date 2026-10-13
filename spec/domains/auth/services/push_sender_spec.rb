# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Auth::Services::PushSender do
  let(:user) { User.create!(phone: '+77030000801', first_name: 'Врач', password: 'password123', password_confirmation: 'password123') }
  let!(:russian) { PushDevice.create!(user:, token: 'ExponentPushToken[ru]', platform: :ios, locale: 'ru', last_seen_at: Time.current) }
  let!(:kazakh) { PushDevice.create!(user:, token: 'ExponentPushToken[kk]', platform: :android, locale: 'kk', last_seen_at: Time.current) }

  def sender(tickets)
    sent = []
    http = lambda do |_url, _headers, payload|
      sent.concat(payload)
      { 'data' => tickets }
    end
    [described_class.new(http:, access_token: nil), sent]
  end

  def message(_locale)
    described_class::Message.new(title: I18n.t('notifications.push.new_request.title'), body: 'b', data: { url: '/x' })
  end

  it 'writes each message in its device\'s language' do
    subject, sent = sender([{ 'status' => 'ok' }, { 'status' => 'ok' }])

    subject.deliver([user]) { |locale| message(locale) }

    expect(sent.to_h { |item| [item[:to], item[:title]] })
      .to eq('ExponentPushToken[ru]' => 'Новая заявка', 'ExponentPushToken[kk]' => 'Жаңа өтінім')
  end

  it 'forgets a phone the app is gone from' do
    subject, = sender([{ 'status' => 'ok' }, { 'status' => 'error', 'details' => { 'error' => 'DeviceNotRegistered' } }])

    subject.deliver([user]) { |locale| message(locale) }

    expect(PushDevice.pluck(:token)).to eq(['ExponentPushToken[ru]'])
  end
end
