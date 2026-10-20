# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WeekHoursHelper do
  Row = Struct.new(:to_range_s)

  def week(hash) = hash.transform_values { |range| [Row.new(range)] }

  it 'joins the days that share hours' do
    weekdays = (1..5).to_h { |wday| [wday, '09:00–17:00'] }.merge(6 => '10:00–14:00')

    expect(helper.week_hours(week(weekdays), closed: true))
      .to eq([['пн–пт', '09:00–17:00'], ['сб', '10:00–14:00'], ['вс', 'закрыто']])
  end

  it 'says "every day" and "round the clock" instead of seven rows' do
    expect(helper.week_hours(week((0..6).to_h { |wday| [wday, '00:00–23:59'] })))
      .to eq([%w[ежедневно круглосуточно]])
  end

  it 'leaves days off out of a dentist line, and names days in Kazakh on a Kazakh page' do
    I18n.with_locale(:kk) do
      expect(helper.week_hours_line(week(1 => '09:00–13:00', 2 => '09:00–13:00'))).to eq('дс–сс 09:00–13:00')
    end
  end
end
