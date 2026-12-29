# frozen_string_literal: true

# How long a doctor's procedure takes at a clinic, set by the clinic. No row:
# half an hour, as before.
class CreateVisitLengths < ActiveRecord::Migration[8.1]
  def change
    create_table :visit_lengths, id: :uuid do |t|
      t.references :clinic_membership, type: :uuid, null: false, foreign_key: true, index: false
      t.references :service, type: :uuid, null: false, foreign_key: true
      t.integer :minutes, null: false
      t.timestamps
      t.index %i[clinic_membership_id service_id], unique: true
      t.check_constraint 'minutes BETWEEN 30 AND 480 AND minutes % 30 = 0', name: 'visit_lengths_in_half_hours'
    end
  end
end
