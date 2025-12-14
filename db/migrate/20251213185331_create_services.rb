# frozen_string_literal: true

class CreateServices < ActiveRecord::Migration[7.2]
  def change
    create_table :services, id: :uuid do |t|
      t.string :name, null: false
      t.string :category, null: false
      t.text :description

      t.timestamps
    end

    add_index :services, :name, unique: true
    add_index :services, :category
  end
end
