# frozen_string_literal: true

# Days a dentist does not see patients — holiday, a course, illness — across
# every clinic they work at. Their hours stay as they are; these dates simply
# offer no free times, and a request for them is refused.
class CreateDaysOff < ActiveRecord::Migration[8.1]
  def change
    create_table :days_off, id: :uuid do |t|
      t.references :dentist_profile, type: :uuid, null: false, foreign_key: true
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.timestamps
    end
    add_index :days_off, %i[dentist_profile_id ends_on]
    add_check_constraint :days_off, 'ends_on >= starts_on', name: 'days_off_ends_after_starts'
  end
end
