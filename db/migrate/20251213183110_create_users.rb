# frozen_string_literal: true

class CreateUsers < ActiveRecord::Migration[7.2]
  def change
    create_table :users, id: :uuid do |t|
      t.string :phone, null: false
      t.string :encrypted_password, null: false
      t.string :email, null: false
      t.boolean :phone_verified, default: false, null: false
      t.boolean :email_verified, default: false, null: false
      t.string :first_name, null: false
      t.string :last_name
      t.string :role, default: 'user', null: false

      t.timestamps
    end

    add_index :users, :phone, unique: true
    add_index :users, :email, unique: true
    add_index :users, :role
  end
end
