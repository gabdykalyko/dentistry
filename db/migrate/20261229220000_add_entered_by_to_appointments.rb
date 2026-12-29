# frozen_string_literal: true

require Rails.root.join('lib/migrations/repeatable_index').to_s

# Who at the clinic wrote the visit in by hand (a call, somebody at the desk).
# Empty for every request a patient sent themselves, and for all older rows.
# Every step may be run again after a run that stopped halfway.
class AddEnteredByToAppointments < ActiveRecord::Migration[8.1]
  include Migrations::RepeatableIndex

  disable_ddl_transaction!

  def up
    add_column :appointments, :entered_by_id, :uuid, if_not_exists: true
    add_index_again :appointments, :entered_by_id
    add_foreign_key :appointments, :users, column: :entered_by_id, on_delete: :nullify, validate: false, if_not_exists: true
    validate_foreign_key :appointments, :users, column: :entered_by_id
    # «Who is calling»: the clinic's own visits with this number.
    add_index_again :appointments, %i[clinic_id guest_phone], where: 'guest_phone IS NOT NULL'
  end

  def down
    remove_index :appointments, %i[clinic_id guest_phone], algorithm: :concurrently, if_exists: true
    remove_column :appointments, :entered_by_id, if_exists: true
  end
end
