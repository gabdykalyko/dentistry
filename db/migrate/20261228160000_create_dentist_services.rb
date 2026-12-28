# frozen_string_literal: true

# The procedures a dentist does (ProcedureChoice), chosen by the dentist. New
# table and a nullable column: nothing existing is rewritten or locked.
class CreateDentistServices < ActiveRecord::Migration[8.1]
  def change
    create_table :dentist_services, id: :uuid do |t|
      t.references :dentist_profile, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :service, type: :uuid, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :dentist_services, %i[dentist_profile_id service_id], unique: true
    add_column :dentist_profiles, :procedures_confirmed_at, :datetime
  end
end
