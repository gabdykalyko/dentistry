# frozen_string_literal: true

class CreateClinicMemberships < ActiveRecord::Migration[7.2]
  def change
    create_table :clinic_memberships, id: :uuid do |t|
      t.uuid :clinic_id, null: false
      t.uuid :dentist_profile_id, null: false
      t.uuid :clinic_branch_id
      t.string :status, default: 'pending_clinic', null: false
      t.datetime :confirmed_by_clinic_at
      t.datetime :confirmed_by_dentist_at

      t.timestamps
    end

    add_index :clinic_memberships,
              %i[clinic_id dentist_profile_id],
              unique: true,
              name: 'index_clinic_memberships_unique'
    add_index :clinic_memberships, :dentist_profile_id
    add_index :clinic_memberships, :status
    add_foreign_key :clinic_memberships, :clinics
    add_foreign_key :clinic_memberships, :dentist_profiles
    add_foreign_key :clinic_memberships, :clinic_branches
  end
end
