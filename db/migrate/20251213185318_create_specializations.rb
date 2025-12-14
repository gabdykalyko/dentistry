# frozen_string_literal: true

class CreateSpecializations < ActiveRecord::Migration[7.2]
  def change
    create_table :specializations, id: :uuid do |t|
      t.string :name, null: false
      t.string :category

      t.timestamps
    end

    add_index :specializations, :name, unique: true
    add_index :specializations, :category
  end
end
