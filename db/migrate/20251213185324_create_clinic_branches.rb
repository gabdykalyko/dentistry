# frozen_string_literal: true

class CreateClinicBranches < ActiveRecord::Migration[7.2]
  def change
    create_table :clinic_branches, id: :uuid do |t|
      t.uuid :clinic_id, null: false
      t.string :name, null: false
      t.text :address, null: false
      t.string :city, null: false
      t.string :phone, null: false

      t.timestamps
    end

    add_index :clinic_branches, :clinic_id
    add_foreign_key :clinic_branches, :clinics
  end
end
