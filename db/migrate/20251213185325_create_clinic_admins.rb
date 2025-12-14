# frozen_string_literal: true

class CreateClinicAdmins < ActiveRecord::Migration[7.2]
  def change
    create_table :clinic_admins, id: :uuid do |t|
      t.uuid :clinic_id, null: false
      t.uuid :user_id, null: false
      t.string :status, default: 'pending', null: false
      t.uuid :invited_by_id
      t.datetime :invited_at
      t.datetime :accepted_at

      t.timestamps
    end

    add_index :clinic_admins, %i[clinic_id user_id], unique: true
    add_index :clinic_admins, :user_id
    add_index :clinic_admins, :status
    add_foreign_key :clinic_admins, :clinics
    add_foreign_key :clinic_admins, :users
    add_foreign_key :clinic_admins, :users, column: :invited_by_id
  end
end
