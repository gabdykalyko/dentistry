# frozen_string_literal: true

class CreateDentistSpecializations < ActiveRecord::Migration[7.2]
  def change
    create_table :dentist_specializations, id: :uuid do |t|
      t.uuid :dentist_profile_id, null: false
      t.uuid :specialization_id, null: false

      t.timestamps
    end

    add_index :dentist_specializations,
              %i[dentist_profile_id specialization_id],
              unique: true,
              name: 'index_dentist_specs_unique'
    add_foreign_key :dentist_specializations, :dentist_profiles
    add_foreign_key :dentist_specializations, :specializations
  end
end
