# frozen_string_literal: true

# One live row per person and clinic, as before; a removed admin's row stays
# for the record, so someone taken off and invited again gets a new one.
class IndexLiveClinicAdmins < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    validate_foreign_key :clinic_admins, column: :removed_by_id
    add_index :clinic_admins, %i[clinic_id user_id], unique: true, where: "status <> 'removed'",
                                                     name: 'index_clinic_admins_live', algorithm: :concurrently
    remove_index :clinic_admins, %i[clinic_id user_id], name: 'index_clinic_admins_on_clinic_id_and_user_id',
                                                        algorithm: :concurrently
  end

  # Going back needs every pair unique again: removed rows that repeat a live
  # one (or each other) cannot be put back under the old index, so they go.
  def down
    execute <<~SQL.squish
      DELETE FROM clinic_admins removed
      WHERE removed.status = 'removed'
        AND EXISTS (SELECT 1 FROM clinic_admins other
                    WHERE other.clinic_id = removed.clinic_id AND other.user_id = removed.user_id
                      AND other.id <> removed.id
                      AND (other.status <> 'removed' OR other.created_at > removed.created_at))
    SQL
    add_index :clinic_admins, %i[clinic_id user_id], unique: true, name: 'index_clinic_admins_on_clinic_id_and_user_id',
                                                     algorithm: :concurrently
    remove_index :clinic_admins, name: 'index_clinic_admins_live', algorithm: :concurrently
  end
end
