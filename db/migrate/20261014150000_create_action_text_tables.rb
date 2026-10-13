# frozen_string_literal: true

# Action Text, for journal articles edited in Avo. Keyed by UUID from the start:
# its rich texts belong to records, and every record here has a UUID key (see
# the Active Storage fix in 20261013170000).
class CreateActionTextTables < ActiveRecord::Migration[8.1]
  def change
    create_table :action_text_rich_texts, id: :uuid do |t|
      t.string :name, null: false
      t.text :body
      t.references :record, null: false, polymorphic: true, index: false, type: :uuid

      t.timestamps

      t.index %i[record_type record_id name], name: 'index_action_text_rich_texts_uniqueness', unique: true
    end
  end
end
