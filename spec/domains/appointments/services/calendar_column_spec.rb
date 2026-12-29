# frozen_string_literal: true

require 'rails_helper'

# The arithmetic of a doctor's day: minutes since midnight in, stretches out.
RSpec.describe Appointments::Services::CalendarColumn do
  def event(from, to) = Appointments::Services::CalendarEvents::Event.new(kind: :visit, from:, to:, record: nil)

  def column(hours: [[600, 780], [840, 1080]], events: [], day_off: false)
    described_class.new(dentist: nil, date: Date.current, hours:, day_off:, events:)
  end

  it 'finds what is free between the visits' do
    expect(column(events: [event(630, 690), event(840, 870)]).free).to eq([[600, 630], [690, 780], [870, 1080]])
  end

  it 'has nothing free and nobody working on a day off', :aggregate_failures do
    off = column(day_off: true)
    expect(off.free).to be_empty
    expect(off.closed(540, 1200)).to eq([[540, 1200]])
  end

  it 'closes the time before, between and after the hours' do
    expect(column.closed(540, 1140)).to eq([[540, 600], [780, 840], [1080, 1140]])
  end

  it 'lists the day in order with the break between two stretches' do
    lines = column(events: [event(600, 780)]).lines.map { |line| [line.kind, line.from, line.to] }
    expect(lines).to eq([[:visit, 600, 780], [:break, 780, 840], [:free, 840, 1080]])
  end

  it 'puts overlapping visits side by side and the next one at full width' do
    placed = column(events: [event(600, 660), event(630, 690), event(690, 720)]).placed
    expect(placed.map { |spot| [spot.event.from, spot.lane, spot.lanes] }).to eq([[600, 0, 2], [630, 1, 2], [690, 0, 1]])
  end
end
