# frozen_string_literal: true

# Time a doctor is taken without a visit: «Занято» or a one-off break. No name
# and no note on purpose, so nothing about a patient can end up here.
# `clinic_id` is whose calendar it was made in, empty for the doctor's own; the
# same for a day off, which a clinic can now set for its own doctor.
class CreateBusyTimes < ActiveRecord::Migration[8.1]
  def change
    create_table :busy_times, id: :uuid do |t|
      t.references :dentist_profile, type: :uuid, null: false, foreign_key: true, index: false
      t.references :clinic, type: :uuid, foreign_key: true
      t.string :kind, null: false, default: 'busy'
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.timestamps
      t.index %i[dentist_profile_id starts_at]
      t.check_constraint 'ends_at > starts_at', name: 'busy_times_ends_after_starts'
      t.exclusion_constraint 'dentist_profile_id WITH =, tsrange(starts_at, ends_at) WITH &&',
                             using: :gist, name: 'busy_times_do_not_overlap'
    end
  end
end
