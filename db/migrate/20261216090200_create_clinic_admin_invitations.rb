# frozen_string_literal: true

# An invitation to run a clinic: a link its owner or admin shares, opened and
# accepted by the invitee while signed in. Only a digest of the link's secret
# is kept. Optionally tied to one Telegram @username.
class CreateClinicAdminInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :clinic_admin_invitations, id: :uuid do |t|
      t.references :clinic, type: :uuid, null: false, foreign_key: true
      t.references :created_by, type: :uuid, foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :token_digest, null: false, index: { unique: true }
      t.string :telegram_username
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.references :accepted_by, type: :uuid, foreign_key: { to_table: :users, on_delete: :nullify }
      t.datetime :revoked_at
      t.references :revoked_by, type: :uuid, foreign_key: { to_table: :users, on_delete: :nullify }
      t.timestamps
    end
  end
end
