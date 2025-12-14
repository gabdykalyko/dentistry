# frozen_string_literal: true

class CreateServiceVariants < ActiveRecord::Migration[7.2]
  def change
    create_table :service_variants, id: :uuid do |t|
      t.uuid :service_id, null: false
      t.string :name, null: false
      t.text :description
      t.integer :position, default: 0, null: false

      t.timestamps
    end

    add_index :service_variants, :service_id
    add_index :service_variants, %i[service_id name], unique: true
    add_foreign_key :service_variants, :services
  end
end
