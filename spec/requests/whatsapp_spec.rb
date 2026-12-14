# frozen_string_literal: true

require 'rails_helper'

# «Написать в WhatsApp»: how people in Almaty talk to a clinic. A wa.me link
# with the first message typed, on the clinic page, the dentist's profile, the
# booking form and «Клиникам». No number, no button.
RSpec.describe 'WhatsApp', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Дент Люкс', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
                   phone: '+77030002001', email: 'wa@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030002002', first_name: 'Айгуль', last_name: 'Сер', password: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    profile
  end

  def wa_links
    response.parsed_body.css('a[href^="https://wa.me/"]').map { |link| link['href'] }
  end

  describe 'the number' do
    it 'is normalised from the ways people type it' do
      ['8 701 123 45 67', '+7 (701) 123-45-67', '77011234567', '7011234567'].each do |typed|
        clinic.update!(whatsapp: typed)
        expect(clinic.reload.whatsapp).to eq('+77011234567')
      end
    end

    it 'refuses what is not a Kazakhstan number, and an empty one removes it' do
      clinic.whatsapp = '12345'
      expect(clinic).not_to be_valid
      expect(clinic.errors.details[:whatsapp]).to include(error: :invalid, value: '+12345')

      clinic.update!(whatsapp: '  ')
      expect(clinic.reload.whatsapp).to be_nil
    end
  end

  describe 'the clinic page' do
    it 'shows nothing without a number' do
      get "/clinic/#{clinic.id}"

      expect(wa_links).to be_empty
      expect(response.body).not_to include('Написать в WhatsApp')
    end

    it 'writes to the clinic with its name in the message' do
      clinic.update!(whatsapp: '+77011234567')

      get "/clinic/#{clinic.id}"

      expect(response.body).to include('Написать в WhatsApp')
      expect(wa_links).to all(start_with('https://wa.me/77011234567?text='))
      expect(CGI.unescape(wa_links.first)).to include('StomDoc', '«Дент Люкс»')
    end

    it 'prints the number the way people write it, not the stored +7XXXXXXXXXX' do
      clinic.update!(whatsapp: '87011234567')

      get "/clinic/#{clinic.id}"

      expect(response.body).to include('+7 701 123 45 67')
    end

    it 'is in Kazakh on the Kazakh page' do
      clinic.update!(whatsapp: '+77011234567')

      get "/kk/clinic/#{clinic.id}"

      expect(response.body).to include('WhatsApp-қа жазу')
      expect(CGI.unescape(wa_links.first)).to include('Сәлеметсіз бе')
    end
  end

  describe "the dentist's profile" do
    it "falls back to the clinic's number and names the dentist and the clinic" do
      clinic.update!(whatsapp: '+77011234567')

      get "/dentist/#{dentist.id}"

      message = CGI.unescape(wa_links.first)
      expect(message).to start_with('https://wa.me/77011234567')
      expect(message).to include('Айгуль Сер', '«Дент Люкс»')
    end

    it "prefers the dentist's own number" do
      clinic.update!(whatsapp: '+77011234567')
      dentist.update!(whatsapp: '+77019998877')

      get "/dentist/#{dentist.id}"

      expect(wa_links.first).to start_with('https://wa.me/77019998877')
    end

    it 'hands the booking form the link, and leaves the key out without one' do
      get "/dentist/#{dentist.id}"
      props = JSON.parse(response.parsed_body.at_css('[data-island="booking-form"]')['data-props'])
      expect(props['clinics'].first).not_to have_key('whatsappUrl')

      clinic.update!(whatsapp: '+77011234567')
      get "/dentist/#{dentist.id}"
      props = JSON.parse(response.parsed_body.at_css('[data-island="booking-form"]')['data-props'])
      expect(props['clinics'].first['whatsappUrl']).to start_with('https://wa.me/77011234567?text=')
    end
  end

  it 'gives the booking dialog the bare number on each free time' do
    get '/dentists/almaty'
    expect(response.body).not_to include('data-slot-whatsapp')

    clinic.update!(whatsapp: '+77011234567')
    get '/dentists/almaty'
    expect(response.body).to include('data-slot-whatsapp="+77011234567"')
  end

  describe '«Клиникам»' do
    around do |example|
      saved = ENV.to_h.slice('SUPPORT_WHATSAPP', 'SUPPORT_EMAIL', 'DEVELOPER_TELEGRAM_URL')
      %w[SUPPORT_WHATSAPP SUPPORT_EMAIL DEVELOPER_TELEGRAM_URL].each { |key| ENV.delete(key) }
      example.run
    ensure
      %w[SUPPORT_WHATSAPP SUPPORT_EMAIL DEVELOPER_TELEGRAM_URL].each { |key| ENV.delete(key) }
      ENV.update(saved)
    end

    it 'offers WhatsApp as the contact when a number is configured' do
      ENV['SUPPORT_WHATSAPP'] = '8 701 555 44 33'

      get '/for-clinics'

      expect(wa_links.first).to start_with('https://wa.me/77015554433?text=')
      expect(response.body).to include(I18n.t('for_clinics.contact.body'))
    end

    it 'ignores a number it cannot read' do
      ENV['SUPPORT_WHATSAPP'] = 'call us'

      get '/for-clinics'

      expect(wa_links).to be_empty
      expect(response.body).to include(I18n.t('for_clinics.contact.body_self'))
    end
  end

  it 'counts a press without anything about who pressed' do
    expect { post '/events', params: { name: 'whatsapp_opened' }, as: :json }
      .to change { AnalyticsEvent.where(name: 'whatsapp_opened').count }.by(1)
    expect(AnalyticsEvent.last.properties).to eq({})
  end
end
