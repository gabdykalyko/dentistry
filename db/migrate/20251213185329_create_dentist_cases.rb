# frozen_string_literal: true

class CreateDentistCases < ActiveRecord::Migration[7.2]
  def change
    create_table :dentist_cases, id: :uuid do |t|
      t.uuid :dentist_profile_id, null: false
      t.string :title, null: false
      t.text :description
      t.string :procedure_type
      t.string :status, default: 'pending', null: false
      t.datetime :reviewed_at
      t.uuid :reviewed_by_id
      t.integer :views_count, default: 0, null: false
      t.datetime :completed_at

      t.timestamps
    end

    add_index :dentist_cases, :dentist_profile_id
    add_index :dentist_cases, :status
    add_index :dentist_cases, :procedure_type
    add_foreign_key :dentist_cases, :dentist_profiles
    add_foreign_key :dentist_cases, :users, column: :reviewed_by_id
  end
end
