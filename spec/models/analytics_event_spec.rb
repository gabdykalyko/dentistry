# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AnalyticsEvent do
  it 'records a known event with the properties it is allowed to carry' do
    event = described_class.track(:search, source: 'web', city: 'almaty', with_query: true)

    expect(event).to be_persisted
    expect(event.properties).to eq('city' => 'almaty', 'with_query' => true)
  end

  it 'refuses an event that is not in the vocabulary' do
    expect { described_class.track(:serch) }.to raise_error(ArgumentError, /Unknown analytics event/)
  end

  it 'refuses a property the event does not list, so nothing personal slips in' do
    expect { described_class.track(:code_sent, phone: '+77015550011') }.to raise_error(ArgumentError, /phone/)
  end

  it 'never breaks the request it describes' do
    allow(described_class).to receive(:create!).and_raise(ActiveRecord::StatementInvalid, 'db is gone')

    expect(described_class.track(:slot_opened)).to be_nil
  end
end
