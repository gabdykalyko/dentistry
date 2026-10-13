# frozen_string_literal: true

# A complaint about a published case: the patient recognising themselves, a
# photo that is somebody else's work, anything that breaks the rules. Anyone
# can file one, with or without an account, because the person most likely to
# need it is a patient who never registered.
class CreateCaseReports < ActiveRecord::Migration[8.1]
  def change
    create_table :case_reports, id: :uuid do |t|
      t.references :dentist_case, type: :uuid, null: false, foreign_key: true
      t.references :reporter, type: :uuid, foreign_key: { to_table: :users }
      t.string :reason, null: false
      t.text :comment
      t.string :status, null: false, default: 'open'
      t.datetime :resolved_at
      t.references :resolved_by, type: :uuid, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :case_reports, :status
  end
end
