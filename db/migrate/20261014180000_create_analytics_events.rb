# frozen_string_literal: true

# Funnel events, counted in our own database: no third party, nothing abroad,
# and no person in them — see AnalyticsEvent.
class CreateAnalyticsEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :analytics_events, id: :uuid do |t|
      t.string :name, null: false
      t.string :source
      t.jsonb :properties, null: false, default: {}
      t.datetime :created_at, null: false
    end

    add_index :analytics_events, %i[name created_at]
  end
end
