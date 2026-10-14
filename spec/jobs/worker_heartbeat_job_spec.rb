# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkerHeartbeatJob do
  around do |example|
    saved = ENV.fetch('HEARTBEAT_URL', nil)
    example.run
  ensure
    ENV['HEARTBEAT_URL'] = saved
  end

  it 'pings the checker' do
    ENV['HEARTBEAT_URL'] = 'https://hc.example.com/ping/abc'
    pinged = []

    described_class.new.perform(http: ->(url) { pinged << url })

    expect(pinged).to eq(['https://hc.example.com/ping/abc'])
  end

  it 'does nothing before there is a checker' do
    ENV['HEARTBEAT_URL'] = nil
    pinged = []

    described_class.new.perform(http: ->(url) { pinged << url })

    expect(pinged).to be_empty
  end

  it 'drops a failed ping instead of retrying it' do
    ENV['HEARTBEAT_URL'] = 'https://hc.example.com/ping/abc'
    allow(Net::HTTP).to receive(:start).and_raise(Net::OpenTimeout)

    expect { described_class.perform_now }.not_to raise_error
  end

  it 'is scheduled in production' do
    tasks = YAML.load_file(Rails.root.join('config/recurring.yml')).fetch('production')

    expect(tasks.values.pluck('class')).to include('WorkerHeartbeatJob', 'PhoneVerificationCleanupJob')
  end
end
