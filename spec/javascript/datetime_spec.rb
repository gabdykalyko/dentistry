# frozen_string_literal: true

require 'rails_helper'
require 'open3'

# The islands run in the patient's browser, so their clock is checked in Node
# with the device set to another zone.
RSpec.describe 'Times on the site' do # rubocop:disable RSpec/DescribeClass
  def evaluate(expression, zone:)
    module_path = Rails.root.join('app/javascript/shared/lib/datetime.ts')
    script = "import * as d from '#{module_path}'; console.log(#{expression})"
    out, err, status = Open3.capture3({ 'TZ' => zone }, 'node', '--no-warnings', '--input-type=module', '-e', script)
    raise err unless status.success?

    out.strip
  end

  %w[Europe/Moscow America/New_York].each do |zone|
    it "reads a 09:00 slot as 09:00 with the phone in #{zone}" do
      expect(evaluate("d.formatTime('2026-12-29T09:00:00+05:00', 'ru-RU')", zone:)).to eq('09:00')
      expect(evaluate("d.formatDay('2026-12-29', 'ru-RU')", zone:)).to include('29')
    end

    it "sends a wished-for time as the clinic's clock with the phone in #{zone}" do
      expect(evaluate("new Date(d.almatyIso('2026-12-29T09:00')).toISOString()", zone:)).to eq('2026-12-29T04:00:00.000Z')
    end
  end

  it 'writes Kazakh dates itself, whatever the browser knows', :aggregate_failures do
    expect(evaluate("d.formatDay('2026-12-29', 'kk-KZ')", zone: 'America/New_York')).to eq('сс, 29 жел.')
    expect(evaluate("d.formatTime('2027-01-05T09:00:00+05:00', 'kk-KZ')", zone: 'Europe/Moscow')).to eq('09:00')
    long = "d.formatInAlmaty('2027-01-05T09:00:00+05:00', 'kk-KZ', { day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' })"
    expect(evaluate(long, zone: 'Asia/Almaty')).to eq('5 қаңтар, 09:00')
  end

  it "counts days by the clinic's calendar, not the phone's" do
    # 20:00 UTC on the 28th is already the 29th in Almaty.
    expect(evaluate("d.almatyDay(0, new Date('2026-12-28T20:00:00Z'))", zone: 'America/New_York')).to eq('2026-12-29')
  end

  it 'leaves no island formatting a time in the device zone' do
    offenders = Rails.root.glob('app/javascript/widgets/*.tsx').select do |file|
      file.read.match?(/new Date\([^)]*\)\.to(Locale(Date|Time)?String|ISOString)/)
    end

    expect(offenders.map { |file| file.basename.to_s }).to be_empty
  end
end
