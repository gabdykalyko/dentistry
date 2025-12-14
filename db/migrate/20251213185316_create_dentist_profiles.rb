# frozen_string_literal: true

class CreateDentistProfiles < ActiveRecord::Migration[7.2]
  def change
    create_table :dentist_profiles, id: :uuid do |t|
      t.uuid :user_id, null: false
      t.integer :years_of_experience
      t.text :bio
      t.string :status, default: 'pending', null: false
      t.datetime :submitted_at
      t.datetime :reviewed_at
      t.uuid :reviewed_by_id

      t.timestamps
    end

    add_index :dentist_profiles, :user_id, unique: true
    add_index :dentist_profiles, :status
    add_foreign_key :dentist_profiles, :users
    add_foreign_key :dentist_profiles, :users, column: :reviewed_by_id
  end
end
