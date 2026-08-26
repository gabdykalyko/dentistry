# frozen_string_literal: true

class CreateWorkSchedules < ActiveRecord::Migration[8.1]
  def change
    # When a dentist actually sees patients at a given clinic. Hangs off the
    # membership for the same reason the price does: the same dentist keeps
    # different hours in different clinics.
    create_table :work_schedules, id: :uuid do |t|
      t.references :clinic_membership, null: false, type: :uuid, foreign_key: true

      t.integer :weekday, null: false # 0 = Sunday, matching Date#wday
      t.time :starts_at, null: false
      t.time :ends_at, null: false

      t.timestamps
    end

    add_index :work_schedules, %i[clinic_membership_id weekday starts_at], unique: true,
                                                                           name: 'index_work_schedules_unique_slot'
    add_check_constraint :work_schedules, 'weekday >= 0 AND weekday <= 6', name: 'work_schedules_weekday_range'
    add_check_constraint :work_schedules, 'ends_at > starts_at', name: 'work_schedules_ends_after_starts'
  end
end
