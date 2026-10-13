# frozen_string_literal: true

# A case becomes something a dentist submits themselves. A real case is not one
# before/after pair: it has stages (before, during, after) and views (front,
# left, right, upper and lower jaw, smile, X-ray), so each photo is its own
# row. The case also gets the catalogue procedure it shows, how long it took,
# roughly what it cost, and when the dentist confirmed the patient's consent.
class AddPhotosToDentistCases < ActiveRecord::Migration[8.1]
  def change
    change_table :dentist_cases, bulk: true do |t|
      t.references :service, type: :uuid, foreign_key: true, null: true
      t.integer :visits_count
      t.decimal :price_from, precision: 10, scale: 2
      t.decimal :price_to, precision: 10, scale: 2
      t.datetime :consent_confirmed_at
    end

    create_table :case_photos, id: :uuid do |t|
      t.references :dentist_case, type: :uuid, null: false, foreign_key: true
      t.string :stage, null: false
      t.string :view, null: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end
  end
end
