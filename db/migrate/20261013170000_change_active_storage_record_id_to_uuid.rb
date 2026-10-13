# frozen_string_literal: true

# Every model here has a UUID primary key, but Active Storage's attachments were
# created with an integer record_id. A UUID written into it is cast to a number
# (its leading digits, or 0), so attachments of different records collide: one
# clinic's photos could show on another, one dentist's case photos on someone
# else's. Nothing displayed photos until clinical cases, which is how it hid.
#
# Variant records (resized copies) attach their file through the same table,
# so they need a UUID key too: that is how Rails creates these tables in a UUID
# app in the first place.
#
# Rows written so far point at the wrong records and cannot be mapped back, so
# they go, and variants are regenerated on demand. Nothing is deployed; locally
# photos are re-created by uploading again.
class ChangeActiveStorageRecordIdToUuid < ActiveRecord::Migration[8.1]
  def up
    execute 'DELETE FROM active_storage_attachments'

    drop_table :active_storage_variant_records
    # Active Storage's own shape for this table, which has no timestamps.
    create_table :active_storage_variant_records, id: :uuid do |t| # rubocop:disable Rails/CreateTableWithTimestamps
      t.belongs_to :blob, null: false, index: false, foreign_key: { to_table: :active_storage_blobs }
      t.string :variation_digest, null: false
      t.index %i[blob_id variation_digest], name: 'index_active_storage_variant_records_uniqueness', unique: true
    end

    remove_index :active_storage_attachments, name: 'index_active_storage_attachments_uniqueness'
    remove_column :active_storage_attachments, :record_id
    # The table was emptied above, so NOT NULL needs no default.
    add_column :active_storage_attachments, :record_id, :uuid, null: false # rubocop:disable Rails/NotNullColumn
    add_index :active_storage_attachments, %i[record_type record_id name blob_id],
              name: 'index_active_storage_attachments_uniqueness', unique: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
