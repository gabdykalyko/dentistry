# frozen_string_literal: true

require 'rails_helper'

# Production's Action Cable adapter is in-process (async): a broadcast reaches
# only the WebSockets held by the process that makes it. Appointment broadcasts
# from wherever it is saved, a request or a job, so this holds only while the
# jobs run as threads of the one Puma process: Solid Queue in Puma in async
# mode (a forked worker's broadcasts reach nobody, checked locally with a real
# Puma and WebSocket) and no Puma cluster. Change any of these and this fails
# until cable.yml moves to solid_cable (docs/decisions.md, ADR 0002).
# rubocop:disable-next RSpec/DescribeClass -- the subject is the configuration, not a class
RSpec.describe 'config/cable.yml' do
  let(:production) { ActiveSupport::ConfigurationFile.parse(Rails.root.join('config/cable.yml'))['production'] }
  let(:puma) { Rails.root.join('config/puma.rb').read }
  let(:compose) { Rails.root.join('docker-compose.yaml').read }

  it 'is in-process, so the jobs run as threads of the one Puma process' do
    expect(production['adapter']).to eq('async')
    expect(puma).to match(/^\s*solid_queue_mode :async$/)
    expect(compose).to include('SOLID_QUEUE_IN_PUMA: "true"')
    expect(compose).not_to include('WEB_CONCURRENCY')
  end
end
