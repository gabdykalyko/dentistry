# frozen_string_literal: true

class CreateOpeningHours < ActiveRecord::Migration[8.1]
  def change
    # When the clinic's doors are open. Separate from a dentist's schedule: the
    # clinic can be open while a particular dentist is not in.
    create_table :opening_hours, id: :uuid do |t|
      t.references :clinic, null: false, type: :uuid, foreign_key: true

      t.integer :weekday, null: false # 0 = Sunday, matching Date#wday
      t.time :opens_at, null: false
      t.time :closes_at, null: false

      t.timestamps
    end

    add_index :opening_hours, %i[clinic_id weekday opens_at], unique: true
    add_check_constraint :opening_hours, 'weekday >= 0 AND weekday <= 6', name: 'opening_hours_weekday_range'
    add_check_constraint :opening_hours, 'closes_at > opens_at', name: 'opening_hours_closes_after_opens'
  end
end
