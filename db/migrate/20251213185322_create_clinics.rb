# frozen_string_literal: true

class CreateClinics < ActiveRecord::Migration[7.2]
  def change
    create_table :clinics, id: :uuid do |t|
      t.string :name, null: false
      t.text :description
      t.text :address, null: false
      t.string :city, null: false
      t.string :phone, null: false
      t.string :email, null: false
      t.string :status, default: 'pending', null: false
      t.datetime :submitted_at
      t.datetime :reviewed_at
      t.uuid :reviewed_by_id

      t.timestamps
    end

    add_index :clinics, :city
    add_index :clinics, :status
    add_index :clinics, :name
    add_foreign_key :clinics, :users, column: :reviewed_by_id
  end
end
