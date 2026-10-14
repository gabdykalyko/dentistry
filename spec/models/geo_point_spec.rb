# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GeoPoint do
  it 'reads a point from the address and rounds it to about a hundred metres' do
    point = described_class.parse('43.2571234, 76.9471234')

    expect(point.to_param).to eq('43.257,76.947')
  end

  it 'refuses what is not a point' do
    expect([described_class.parse(nil), described_class.parse('abc'), described_class.parse('91,10'),
            described_class.parse('43.2;76.9')]).to all(be_nil)
  end

  it 'measures the same in Ruby and in SQL' do
    point = described_class.parse('43.257,76.947')
    fragment, *binds = point.distance_sql('t')
    sql = ActiveRecord::Base.sanitize_sql_array(
      ["SELECT #{fragment} FROM (SELECT 43.240518 AS latitude, 76.889871 AS longitude) t", *binds]
    )

    expect(point.distance_km_to(43.240518, 76.889871)).to be_within(0.05).of(4.98)
    expect(ActiveRecord::Base.connection.select_value(sql).to_f).to be_within(0.001).of(point.distance_km_to(43.240518, 76.889871))
  end
end
