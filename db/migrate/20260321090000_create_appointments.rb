# frozen_string_literal: true

class CreateAppointments < ActiveRecord::Migration[7.2]
  def change
    create_table :appointments, id: :uuid do |t|
      t.uuid :patient_id, null: false
      t.uuid :dentist_profile_id, null: false
      t.uuid :clinic_id, null: false
      t.uuid :clinic_branch_id
      t.datetime :requested_at, null: false
      t.text :comment
      t.string :status, null: false, default: 'pending'
      t.datetime :responded_at
      t.datetime :scheduled_at
      t.timestamps
    end

    add_index :appointments, :patient_id
    add_index :appointments, :dentist_profile_id
    add_index :appointments, :clinic_id
    add_index :appointments, :clinic_branch_id
    add_index :appointments, :status
    add_index :appointments, :requested_at

    add_foreign_key :appointments, :users, column: :patient_id
    add_foreign_key :appointments, :dentist_profiles
    add_foreign_key :appointments, :clinics
    add_foreign_key :appointments, :clinic_branches
  end
end
