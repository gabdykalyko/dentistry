# frozen_string_literal: true

require 'rails_helper'

# The initializer is loaded here on purpose rather than reimplemented: what is
# worth testing is the configuration that will actually run in production, and
# the one thing in it that fails silently if Sentry ever renames a key.
# rubocop:disable-next RSpec/DescribeClass -- the subject is the initializer, not a class
RSpec.describe 'config/initializers/sentry.rb' do
  def load_initializer
    load Rails.root.join('config/initializers/sentry.rb')
  end

  after { Sentry.close if Sentry.initialized? }

  it 'stays out of the way when no DSN is configured' do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('SENTRY_DSN').and_return(nil)

    load_initializer

    expect(Sentry.initialized?).to be(false)
  end

  context 'with a DSN' do
    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:[]).with('SENTRY_DSN').and_return('https://public@example.invalid/1')
      allow(ENV).to receive(:fetch).with('SENTRY_DSN').and_return('https://public@example.invalid/1')

      load_initializer
    end

    it 'tags errors with the commit the image was built from' do
      allow(ENV).to receive(:[]).with('SENTRY_RELEASE').and_return(nil)
      allow(ENV).to receive(:[]).with('SOURCE_COMMIT').and_return('abc1234')

      load_initializer

      expect(Sentry.configuration.release).to eq('abc1234')
    end

    it 'initializes without sending the phone number a user signs in with' do
      expect(Sentry.initialized?).to be(true)
      expect(Sentry.configuration.send_default_pii).to be(false)
    end

    # SmsDeliveryJob's arguments are a phone number and a live one-time code, and
    # sentry-rails reports a failed job's arguments. Every production send fails
    # until a provider is wired up, so this is the difference between "no SMS
    # yet" and "every code we issue is posted to a third party".
    it 'strips job arguments before an event leaves the process' do
      event = Sentry.get_current_client.event_from_message('SmsDeliveryJob failed')
      event.extra = { active_job: 'SmsDeliveryJob', arguments: ['+77015550011', 'Код подтверждения: 123456'] }

      scrubbed = Sentry.configuration.before_send.call(event, nil)

      expect(scrubbed.extra[:arguments]).to eq('[filtered]')
      expect(scrubbed.extra.to_s).not_to include('123456')
    end

    # Rails writes the values into the SQL here (query log tags), so a query in
    # the trail would carry a patient's name and phone.
    it 'keeps no SQL in the trail before an error' do
      expect(Sentry.configuration.rails.active_support_logger_subscription_items['sql.active_record']).to eq(%i[name cached])
    end

    it 'strips the row PostgreSQL quotes in its error' do
      error = StandardError.new("PG::NotNullViolation: ERROR: null value\nDETAIL:  Failing row contains (Камила, +77011234567).\n")
      event = Sentry.get_current_client.event_from_exception(error)

      expect(Sentry.configuration.before_send.call(event, nil).to_h.to_s).to include('null value').and(exclude_patient)
    end

    def exclude_patient = satisfy('carry no patient') { |text| text.exclude?('Камила') && text.exclude?('77011234567') }

    it 'leaves events that carry no job arguments alone' do
      event = Sentry.get_current_client.event_from_message('something else broke')
      event.extra = { controller: 'DentistsController' }

      scrubbed = Sentry.configuration.before_send.call(event, nil)

      expect(scrubbed.extra).to eq({ controller: 'DentistsController' })
    end
  end
end
