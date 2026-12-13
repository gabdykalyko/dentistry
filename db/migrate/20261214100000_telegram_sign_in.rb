# frozen_string_literal: true

# Beta: everyone signs in through the Telegram bot; phone numbers and one-time
# codes are gone (docs/decisions.md, "Telegram-only sign-in for the beta").
# The phone column stays, optional, so a phone can come back at launch without
# a data migration.
class TelegramSignIn < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_column :users, :telegram_id, :bigint
    add_column :users, :telegram_username, :string
    add_index :users, :telegram_id, unique: true, algorithm: :concurrently
    change_column_null :users, :phone, true

    # One row per "Войти через Telegram" press (browser or app), and per staff
    # invite link from the panel. The browser keeps a secret; the bot confirms.
    create_table :telegram_logins, id: :uuid do |t|
      t.string :token, null: false
      t.string :poll_secret_digest
      t.string :purpose, null: false, default: 'login'
      t.string :status, null: false, default: 'pending'
      t.references :user, type: :uuid, foreign_key: { on_delete: :cascade }
      t.string :client_info
      t.datetime :expires_at, null: false
      t.timestamps
    end
    add_index :telegram_logins, :token, unique: true, algorithm: :concurrently

    drop_table :phone_verifications do |t|
      t.string :phone, null: false
      t.string :code_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :verified_at
      t.datetime :consumed_at
      t.integer :attempts, default: 0, null: false
      t.string :request_ip
      t.timestamps
    end
  end
end
