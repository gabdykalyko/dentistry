# frozen_string_literal: true

class AllowGuestAppointments < ActiveRecord::Migration[7.2]
  def change
    change_column_null :appointments, :patient_id, true

    add_column :appointments, :guest_name, :string
    add_column :appointments, :guest_phone, :string

    add_index :appointments, :guest_phone
  end
end
