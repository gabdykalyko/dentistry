# frozen_string_literal: true

class CreatePhoneVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :phone_verifications, id: :uuid do |t|
      t.string :phone, null: false
      t.string :code_digest, null: false
      t.datetime :expires_at, null: false
      t.integer :attempts, null: false, default: 0
      t.datetime :verified_at
      t.datetime :consumed_at
      t.string :request_ip

      t.timestamps
    end

    # Rate limiting counts recent rows per phone and per IP.
    add_index :phone_verifications, %i[phone created_at]
    add_index :phone_verifications, %i[request_ip created_at]
    # Looking up "is this phone verified and still unused?".
    add_index :phone_verifications, %i[phone verified_at consumed_at]
  end
end
