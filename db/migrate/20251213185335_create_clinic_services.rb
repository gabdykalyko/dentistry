# frozen_string_literal: true

class CreateClinicServices < ActiveRecord::Migration[7.2]
  def change
    create_table :clinic_services, id: :uuid do |t|
      t.uuid :clinic_id, null: false
      t.uuid :service_id, null: false
      t.uuid :service_variant_id
      t.decimal :price_from, precision: 10, scale: 2
      t.decimal :price_to, precision: 10, scale: 2
      t.text :notes

      t.timestamps
    end

    add_index :clinic_services,
              %i[clinic_id service_id service_variant_id],
              unique: true,
              name: 'index_clinic_services_unique'
    add_index :clinic_services, :clinic_id
    add_index :clinic_services, :service_id
    add_foreign_key :clinic_services, :clinics
    add_foreign_key :clinic_services, :services
    add_foreign_key :clinic_services, :service_variants
  end
end
