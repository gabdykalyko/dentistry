# frozen_string_literal: true

# Empty: the doctor's own day off, at every clinic (all the rows there are).
# Filled: that clinic closed the day for its doctor, other clinics are not
# touched.
class AddClinicToDaysOff < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :days_off, :clinic, type: :uuid, index: { algorithm: :concurrently }
    add_foreign_key :days_off, :clinics, validate: false
    validate_foreign_key :days_off, :clinics
  end
end
