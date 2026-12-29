# frozen_string_literal: true

require Rails.root.join('lib/migrations/repeatable_index').to_s

# Empty: the doctor's own day off, at every clinic (all the rows there are).
# Filled: that clinic closed the day for its doctor, other clinics are not
# touched. Every step may be run again after a run that stopped halfway.
class AddClinicToDaysOff < ActiveRecord::Migration[8.1]
  include Migrations::RepeatableIndex

  disable_ddl_transaction!

  def up
    add_column :days_off, :clinic_id, :uuid, if_not_exists: true
    add_index_again :days_off, :clinic_id
    add_foreign_key :days_off, :clinics, validate: false, if_not_exists: true
    validate_foreign_key :days_off, :clinics
  end

  def down
    remove_column :days_off, :clinic_id, if_exists: true
  end
end
