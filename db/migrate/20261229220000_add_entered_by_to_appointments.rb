# frozen_string_literal: true

# Who at the clinic wrote the visit in by hand (a call, somebody at the desk).
# Empty for every request a patient sent themselves, and for all older rows.
class AddEnteredByToAppointments < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :appointments, :entered_by, type: :uuid, index: { algorithm: :concurrently }
    add_foreign_key :appointments, :users, column: :entered_by_id, on_delete: :nullify, validate: false
    validate_foreign_key :appointments, :users, column: :entered_by_id
    # «Who is calling»: the clinic's own visits with this number.
    add_index :appointments, %i[clinic_id guest_phone], where: 'guest_phone IS NOT NULL', algorithm: :concurrently
  end
end
