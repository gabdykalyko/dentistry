# frozen_string_literal: true

require 'rails_helper'

# /app is the Expo app's web build (ADR 0001): one page for every address under
# it, carrying what a static file cannot (CSRF token, bot, language), never
# cached, never indexed.
RSpec.describe 'The app under /app', type: :request do
  let(:shell) { AppShellController::SHELL }
  let(:exported) do
    <<~HTML
      <!doctype html>
      <html lang="en">
        <head><title>StomDoc</title></head>
        <body><div id="root"></div><script src="/app/_expo/static/js/web/entry-abc.js" defer></script></body>
      </html>
    HTML
  end

  around do |example|
    existed = shell.exist?
    original = shell.read if existed
    FileUtils.mkdir_p(shell.dirname)
    shell.write(exported)
    example.run
  ensure
    existed ? shell.write(original) : FileUtils.rm_f(shell)
  end

  before { allow(Auth::Services::TelegramBot).to receive(:username).and_return('stomdoc_test_bot') }

  it 'serves the page at /app and at any address under it' do
    %w[/app /app/inbox /app/request/123 /app/dentist/abc].each do |path|
      get path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<div id="root"></div>', 'entry-abc.js')
    end
  end

  it 'carries the CSRF token and the bot, and is neither cached nor indexed' do
    allow_any_instance_of(AppShellController).to receive(:protect_against_forgery?).and_return(true) # rubocop:disable RSpec/AnyInstance
    get '/app/inbox'

    expect(response.body).to match(/<meta name="csrf-token" content="[^"]+"/)
    expect(response.body).to include('<meta name="telegram-bot" content="stomdoc_test_bot"')
    expect(response.headers['Cache-Control']).to eq('no-cache')
    expect(response.headers['X-Robots-Tag']).to eq('noindex, nofollow')
  end

  it 'speaks Russian by default and Kazakh when asked or when coming from a /kk page' do
    get '/app'
    expect(response.body).to include('<html lang="ru">')

    get '/app', params: { lang: 'kk' }
    expect(response.body).to include('<html lang="kk">')

    # Remembered for a reload that says nothing.
    get '/app/inbox'
    expect(response.body).to include('<html lang="kk">')

    get '/app', headers: { 'Referer' => 'http://www.example.com/dentists/almaty' }
    expect(response.body).to include('<html lang="ru">')

    get '/app', headers: { 'Referer' => 'http://www.example.com/kk/dentists/almaty' }
    expect(response.body).to include('<html lang="kk">')
  end

  it 'does not answer a missing script with the page' do
    get '/app/_expo/static/js/web/missing.js'

    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include('id="root"')
  end

  it 'says so when the web build is missing' do
    FileUtils.rm_f(shell)

    get '/app'

    expect(response).to have_http_status(:service_unavailable)
  end

  it 'lets the browser keep hashed scripts for a year' do
    middleware = AppWebCache.new(->(_env) { [200, {}, ['']] })

    _, headers, = middleware.call('PATH_INFO' => '/app/_expo/static/js/web/entry-abc.js')
    expect(headers['cache-control']).to eq(AppWebCache::CACHE_CONTROL)

    _, headers, = middleware.call('PATH_INFO' => '/app/inbox')
    expect(headers['cache-control']).to be_nil
  end
end
