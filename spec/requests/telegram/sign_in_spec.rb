# frozen_string_literal: true

require 'rails_helper'

# Beta: the only way in is the Telegram bot. The browser (or app) starts a
# login, the bot confirms it through the webhook, the client polls and gets a
# session (site) or a token (app).
# rubocop:disable-next RSpec/MultipleMemoizedHelpers, RSpec/MultipleExpectations -- one sign-in is one story, told end to end
RSpec.describe 'Telegram sign-in', type: :request do
  let(:sent) { [] }
  let(:token) { SecureRandom.alphanumeric(32) }
  let(:secret) { SecureRandom.alphanumeric(43) }
  let(:from) { { 'id' => 501_001, 'first_name' => 'Айгерим', 'last_name' => 'Б', 'username' => 'aigerim' } }

  before do
    allow(Auth::Services::TelegramBot).to receive_messages(configured?: true, username: 'dentistry_test_bot')
    allow(Auth::Services::TelegramBot).to receive(:call) do |method, params = {}|
      sent << [method, params]
      { 'ok' => true }
    end
  end

  def start(device: nil)
    graphql_request(query: start_telegram_login_mutation,
                    variables: { input: { token:, secret:, device: }.compact })
  end

  def poll(with: secret, api: false, login_token: token)
    if api
      host! 'localhost'
      post '/graphql', params: { query: poll_telegram_login_mutation, variables: { input: { token: login_token, secret: with } }.to_json },
                       headers: { GraphqlController::API_CLIENT_HEADER => 'test' }
      return response.parsed_body.dig('data', 'pollTelegramLogin')
    end

    graphql_request(query: poll_telegram_login_mutation,
                    variables: { input: { token: login_token, secret: with } }).dig('data', 'pollTelegramLogin')
  end

  # The update as a positional Hash: string keys in a bare hash would be taken
  # for keyword arguments.
  def webhook(update, secret_header = Auth::Services::TelegramBot.webhook_secret)
    post '/telegram/webhook', params: update.to_json,
                              headers: { 'CONTENT_TYPE' => 'application/json', 'X-Telegram-Bot-Api-Secret-Token' => secret_header }
  end

  # «Подтвердить»: where the sign-in has a code, the button with the right one,
  # unless told otherwise.
  def press(verb, who: from, login_token: token, code: :right)
    login = TelegramLogin.find_by(token: login_token)
    code = login.code if code == :right && login&.match_code?
    code = nil if verb != 'ok' || code == :right
    webhook({ 'callback_query' => { 'id' => 'cb', 'from' => who, 'data' => [verb, login_token, code].compact.join(':'),
                                    'message' => { 'message_id' => 7, 'chat' => { 'id' => who['id'] } } } })
  end

  def current_user_name
    graphql_request(query: '{ currentUser { firstName } }').dig('data', 'currentUser', 'firstName')
  end

  it 'knows the bot, so a client can open the link inside the click' do
    expect(graphql_request(query: '{ telegramLoginBot }').dig('data', 'telegramLoginBot')).to eq('dentistry_test_bot')
  end

  it 'signs a new person up on the site: the bot asks, they confirm, the browser gets a session' do
    expect(start.dig('data', 'startTelegramLogin', 'url')).to eq("https://t.me/dentistry_test_bot?start=login_#{token}")
    expect(poll['status']).to eq('PENDING')

    webhook({ 'message' => { 'chat' => { 'id' => 501_001, 'type' => 'private' }, 'from' => from,
                             'text' => "/start login_#{token}" } })
    buttons = sent.last[1][:reply_markup][:inline_keyboard].flatten.pluck(:callback_data)
    code = TelegramLogin.find_by!(token:).code
    expect(buttons).to include("ok:#{token}:#{code}", "no:#{token}")
    expect(buttons.grep(/\Aok:#{token}:[1-9]\d\z/).uniq.size).to eq(3)

    expect { press('ok') }.to change(User, :count).by(1)
    user = User.find_by!(telegram_id: 501_001)
    expect([user.first_name, user.last_name, user.telegram_username, user.phone]).to eq(['Айгерим', 'Б', 'aigerim', nil])

    expect(poll['status']).to eq('CONFIRMED')
    expect(current_user_name).to eq('Айгерим')
    travel(TelegramLogin::REPEAT_WINDOW + 1.second) { expect(poll['status']).to eq('EXPIRED') }
  end

  it 'gives the app a token instead of a cookie' do
    start(device: 'StomDoc, iPhone')
    expect(TelegramLogin.last.client_info).to eq('Приложение StomDoc, iPhone')
    press('ok')

    answer = poll(api: true)
    expect(answer['status']).to eq('CONFIRMED')
    expect(answer['token']).to be_present
    expect(graphql_request(query: '{ currentUser { firstName } }', token: answer['token'])
             .dig('data', 'currentUser', 'firstName')).to eq('Айгерим')
  end

  it 'names the device itself, so a caller cannot write the confirmation for a phishing link' do
    start(device: '<b>Ваш iPhone</b>: подтвердите запись к врачу')
    webhook({ 'message' => { 'chat' => { 'id' => 501_001, 'type' => 'private' }, 'from' => from,
                             'text' => "/start login_#{token}" } })

    question = sent.last[1][:text]
    expect(question).to include('Устройство: Приложение StomDoc, iPhone', 'Если ссылку вам прислали')
    expect(question).not_to include('подтвердите запись', '<b>')

    other_token = SecureRandom.alphanumeric(32)
    graphql_request(query: start_telegram_login_mutation,
                    variables: { input: { token: other_token, secret:, device: 'что угодно' } })
    expect(TelegramLogin.find_by!(token: other_token).client_info).to eq('Приложение StomDoc')
  end

  it 'makes the token and the secret for the app, which has no secure random source' do
    query = <<~GRAPHQL
      mutation($input: StartTelegramLoginInput!) { startTelegramLogin(input: $input) { url token secret errors { code } } }
    GRAPHQL
    started = graphql_request(query:, variables: { input: { device: 'Приложение, Android' } }).dig('data', 'startTelegramLogin')
    expect(started['url']).to eq("https://t.me/dentistry_test_bot?start=login_#{started['token']}")
    expect(started['secret'].length).to eq(43)

    press('ok', login_token: started['token'])
    expect(poll(with: started['secret'], api: true, login_token: started['token'])['status']).to eq('CONFIRMED')
  end

  it 'signs an existing Telegram user into the same account' do
    existing = User.create!(first_name: 'Старый', telegram_id: 501_001, password: 'x' * 32)
    start
    expect { press('ok') }.not_to change(User, :count)
    expect(poll.dig('user', 'id')).to eq(existing.id)
  end

  it 'keeps the @username as Telegram has it now, and takes it from an account that no longer holds it' do
    existing = User.create!(first_name: 'Айгерим', telegram_id: 501_001, telegram_username: 'old_name', password: 'x' * 32)
    stale = User.create!(first_name: 'Бывший', telegram_id: 501_002, telegram_username: 'Aigerim', password: 'x' * 32)

    start
    press('ok')

    expect(existing.reload.telegram_username).to eq('aigerim')
    expect(stale.reload.telegram_username).to be_nil
    invitation = ClinicAdminInvitation.new(telegram_username: 'aigerim')
    expect([invitation.meant_for?(existing), invitation.meant_for?(stale)]).to eq([true, false])
  end

  it 'gives nothing to someone holding the link but not the browser secret' do
    start
    press('ok')
    answer = poll(with: 'x' * 43)
    expect(answer).to include('status' => 'EXPIRED', 'token' => nil, 'user' => nil)
  end

  it 'lets the person refuse a login they did not start' do
    start
    press('no')
    expect(poll['status']).to eq('REJECTED')
    expect(User.where(telegram_id: 501_001)).to be_empty
  end

  it 'stops working after ten minutes' do
    start
    travel 11.minutes do
      press('ok')
      expect(poll['status']).to eq('EXPIRED')
    end
  end

  it 'ignores webhook posts without Telegram\'s secret' do
    start
    webhook({ 'callback_query' => { 'data' => "ok:#{token}", 'from' => from } }, 'nope')
    expect(response).to have_http_status(:unauthorized)
    expect(TelegramLogin.find_by(token:)).to be_pending
  end

  it 'says it is unavailable when no bot is configured' do
    allow(Auth::Services::TelegramBot).to receive(:username).and_return(nil)
    expect(start.dig('data', 'startTelegramLogin', 'errors')).to eq([{ 'code' => 'TELEGRAM_UNAVAILABLE', 'field' => nil }])
  end

  it 'rejects a malformed token or a short secret' do
    errors = graphql_request(query: start_telegram_login_mutation,
                             variables: { input: { token: 'short', secret: } }).dig('data', 'startTelegramLogin', 'errors')
    expect(errors.pluck('code')).to eq(['VALIDATION_ERROR'])
  end

  it 'leaves no other way in: Devise\'s password and sign-up pages are not routed' do
    User.create!(first_name: 'Админ', email: 'admin@example.com', password: 'password123', role: :admin)

    post '/users/sign_in', params: { user: { email: 'admin@example.com', password: 'password123' } }
    expect(response).to have_http_status(:not_found)
    post '/users', params: { user: { email: 'new@example.com', password: 'password123' } }
    expect(response).to have_http_status(:not_found)
    expect(current_user_name).to be_nil
  end

  it 'signs out of the site' do
    login_as(User.create!(first_name: 'Айгерим', telegram_id: 501_001, password: 'x' * 32))
    delete '/users/sign_out'
    expect(current_user_name).to be_nil
  end

  it 'makes a copy of the session cookie taken before signing out worthless' do
    login_as(User.create!(first_name: 'Айгерим', telegram_id: 501_001, password: 'x' * 32))
    copied = cookies['_dentistry_session']
    expect(copied).to be_present

    delete '/users/sign_out'
    cookies['_dentistry_session'] = copied

    expect(current_user_name).to be_nil
  end

  describe 'number matching: the code on the sign-in screen' do
    it 'asks an app that says it shows the code to have it matched' do
      query = <<~GQL
        mutation($input: StartTelegramLoginInput!) { startTelegramLogin(input: $input) { token secret code errors { code } } }
      GQL
      started = graphql_request(query:, variables: { input: { device: 'StomDoc, iPhone', showsCode: true } })
                .dig('data', 'startTelegramLogin')

      expect(started['code']).to match(/\A[1-9]\d\z/)
      expect(TelegramLogin.find_by!(token: started['token'])).to be_match_code
    end

    def start_answer(device: nil, login_token: token)
      query = <<~GRAPHQL
        mutation($input: StartTelegramLoginInput!) { startTelegramLogin(input: $input) { code errors { code } } }
      GRAPHQL
      input = { token: login_token, secret:, device: }.compact
      graphql_request(query:, variables: { input: }).dig('data', 'startTelegramLogin')
    end

    def question
      webhook({ 'message' => { 'chat' => { 'id' => 501_001, 'type' => 'private' }, 'from' => from,
                               'text' => "/start login_#{token}" } })
      sent.last[1]
    end

    def expect_refused
      expect(poll['status']).to eq('REJECTED')
      expect(User.where(telegram_id: 501_001)).to be_empty
    end

    it 'gives the site the code the bot offers among others, with no plain button' do
      code = start_answer['code']
      expect(code).to match(/\A[1-9]\d\z/)

      asked = question
      expect(asked[:text]).to include('Нажмите код')
      buttons = asked[:reply_markup][:inline_keyboard].flatten
      expect(buttons.pluck(:text)).to include(code)
      expect(buttons.pluck(:callback_data)).not_to include("ok:#{token}")
    end

    it 'ends the sign-in on a wrong code: the right one afterwards is too late' do
      right = start_answer['code']
      press('ok', code: ((10..99).map(&:to_s) - [right]).first)
      expect(sent.last[1][:text]).to include('Код не совпал')

      press('ok')
      expect_refused
    end

    it 'refuses the code of another sign-in' do
      mine = start_answer['code']
      other = nil
      other = SecureRandom.alphanumeric(32) while other.nil? || TelegramLogin.new(token: other).code == mine

      press('ok', code: start_answer(login_token: other)['code'])

      expect_refused
      expect(TelegramLogin.find_by!(token: other)).to be_pending
    end

    it 'refuses a confirmation without a code' do
      start
      press('ok', code: nil)
      expect_refused
    end

    it 'takes no code after ten minutes' do
      start
      travel 11.minutes do
        press('ok')
        expect(sent.last[1][:text]).to include('больше не действует')
        expect(poll['status']).to eq('EXPIRED')
      end
      expect(User.where(telegram_id: 501_001)).to be_empty
    end

    it 'takes the code once: pressed again, by anybody, it changes nothing' do
      start
      press('ok')
      press('ok', who: from.merge('id' => 501_009))

      expect(sent.last[1][:text]).to include('больше не действует')
      expect(User.where(telegram_id: 501_009)).to be_empty
      expect(poll.dig('user', 'telegramUsername')).to eq('aigerim')
      travel(TelegramLogin::REPEAT_WINDOW + 1.second) { expect(poll['status']).to eq('EXPIRED') }
    end

    # The installed app shows no code: it must go on signing in.
    it 'keeps the plain button for the app, which names its phone' do
      expect(start_answer(device: 'StomDoc, iPhone')['code']).to be_nil

      expect(question[:reply_markup][:inline_keyboard].flatten.pluck(:callback_data)).to eq(["ok:#{token}", "no:#{token}"])
      press('ok')
      expect(poll(api: true)['status']).to eq('CONFIRMED')
    end

    it 'tells whoever gets the plain button that a screen with a code means «Это не я»' do
      start_answer(device: 'StomDoc, iPhone')
      expect(question[:text]).to include('Это вход без кода', 'нажмите «Это не я»')
    end

    it 'does not hand out a confirmed sign-in after its ten minutes' do
      start
      press('ok')
      travel 11.minutes do
        expect(poll).to include('status' => 'EXPIRED', 'token' => nil, 'user' => nil)
      end
    end

    # Two presses at once: each reads the row while it is still open. The second
    # must read it again under the lock, not trust what it read first.
    it 'keeps a refusal when another press read the sign-in before it' do
      start
      stale = TelegramLogin.find_by!(token:)
      press('no')
      allow(TelegramLogin).to receive(:find_by).and_return(stale)

      press('ok')

      expect(sent.last[1][:text]).to include('больше не действует')
      expect(stale.reload).to be_rejected
      expect(User.where(telegram_id: 501_001)).to be_empty
    end

    it 'offers the same three codes every time the link is opened' do
      start
      offered = Array.new(4) { question[:reply_markup][:inline_keyboard].first.pluck(:text) }
      expect(offered.uniq.size).to eq(1)
    end

    it "keeps the sign-in's token and code out of the log" do
      start
      question
      expect(request.filtered_parameters.to_s).not_to include(token)
      press('ok')
      expect(request.filtered_parameters.to_s).not_to include(token, 'ok:')
      expect(request.filtered_parameters.dig('callback_query', 'data')).to eq('[FILTERED]')
    end

    it 'asks the app for the code too once TELEGRAM_CODE_REQUIRED is on' do
      allow(TelegramLogin).to receive(:code_required?).and_return(true)

      expect(start_answer(device: 'StomDoc, iPhone')['code']).to be_present
      press('ok', code: nil)
      expect_refused
    end
  end

  describe 'staff invites from the panel' do
    let(:clinic) do
      Clinic.create!(name: 'Тест', city: 'Алматы', address: 'ул. 1', phone: '+77010000000', email: 'c@example.com', status: :approved)
    end
    let(:admin) { User.create!(first_name: 'Админ', role: :admin, password: 'x' * 32) }

    def onboard(role: 'dentist')
      Clinics::Services::StaffOnboarding.new(clinic:, first_name: 'Ербол', last_name: 'К', role:, by: admin).call
    end

    it 'makes whoever opens the link that dentist' do
      invite = onboard.invite
      webhook({ 'message' => { 'chat' => { 'id' => 501_001, 'type' => 'private' }, 'from' => from,
                               'text' => "/start invite_#{invite.token}" } })
      expect(sent.last[1][:text]).to include('Ербол К')

      press('ok', login_token: invite.token)
      dentist = invite.user.reload
      expect(dentist.telegram_id).to eq(501_001)
      expect(dentist.dentist_profile).to be_approved
      expect(invite.reload).to be_used
    end

    it 'hands the roles to an account the person already has' do
      patient = User.create!(first_name: 'Пациент', telegram_id: 501_001, password: 'x' * 32)
      result = onboard(role: 'both')
      press('ok', login_token: result.invite.token)

      expect(patient.reload.dentist_profile).to be_present
      expect(patient.can_manage_clinic?(clinic)).to be(true)
      expect(User.exists?(result.user.id)).to be(false)
    end
  end

  describe 'notifications through the bot' do
    include ActiveJob::TestHelper

    it 'tells the dentist about a new request with a link to the patient, and the patient about the answer' do
      dentist = User.create!(first_name: 'Врач', telegram_id: 600_001, password: 'x' * 32)
      patient = User.create!(first_name: 'Пациент <b>', telegram_id: 600_002, telegram_username: 'pat', password: 'x' * 32)
      clinic = Clinic.create!(name: 'Тест', city: 'Алматы', address: 'ул. 1', phone: '+77010000000', email: 'c@example.com',
                              status: :approved)
      profile = dentist.create_dentist_profile!(status: :approved)
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active)

      perform_enqueued_jobs do
        appointment = Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: 2.days.from_now.change(hour: 10),
                                          status: :pending)
        appointment.update!(status: :confirmed, responded_at: Time.current)
      end

      to_dentist = sent.find { |method, params| method == 'sendMessage' && params[:chat_id] == 600_001 }
      expect(to_dentist[1][:text]).to include('<a href="https://t.me/pat">Пациент &lt;b&gt;</a>')
      to_patient = sent.find { |method, params| method == 'sendMessage' && params[:chat_id] == 600_002 }
      expect(to_patient[1][:text]).to include('Приём подтверждён')
    end
  end
end
