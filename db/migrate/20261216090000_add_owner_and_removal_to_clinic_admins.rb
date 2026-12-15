# frozen_string_literal: true

# A clinic's admins become owners and admins (docs/decisions.md, «Права на
# клинику»): the owner is whoever registered it, cannot be taken off by
# another admin, and a clinic always keeps one. Taking an admin off keeps the
# row (who removed them and when) instead of deleting it.
class AddOwnerAndRemovalToClinicAdmins < ActiveRecord::Migration[8.1]
  class MigrationClinicAdmin < ActiveRecord::Base
    self.table_name = 'clinic_admins'
  end

  def up
    add_column :clinic_admins, :role, :string, null: false, default: 'admin'
    add_column :clinic_admins, :removed_at, :datetime
    add_reference :clinic_admins, :removed_by, type: :uuid, index: false
    # Checked in the next migration, without holding writes here.
    add_foreign_key :clinic_admins, :users, column: :removed_by_id, on_delete: :nullify, validate: false

    # The first admin of each clinic registered it (ClinicCard#create) or was
    # put there first by staff: they become its owner. Only the new column is
    # written, so going back loses nothing.
    MigrationClinicAdmin.reset_column_information
    MigrationClinicAdmin.where(status: 'active').order(:clinic_id, :created_at).group_by(&:clinic_id).each_value do |admins|
      MigrationClinicAdmin.where(id: admins.first.id).update_all(role: 'owner') # rubocop:disable Rails/SkipsModelValidations
    end
  end

  def down
    remove_foreign_key :clinic_admins, column: :removed_by_id
    remove_column :clinic_admins, :removed_by_id
    remove_column :clinic_admins, :removed_at
    remove_column :clinic_admins, :role
  end
end
