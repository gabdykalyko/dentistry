# frozen_string_literal: true

# The journal: articles on conditions and treatment, informal "what is new"
# notes, and short facts. Articles and facts are medical information, so they
# carry the dentist who checked them; a speciality or procedure links an
# article to the dentists who treat it.
class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts, id: :uuid do |t|
      t.string :kind, null: false
      t.string :status, null: false, default: 'draft'
      t.string :locale, null: false, default: 'ru'
      t.string :title, null: false
      t.string :slug, null: false
      t.text :summary
      t.datetime :published_at
      t.references :reviewed_by_dentist, type: :uuid, foreign_key: { to_table: :dentist_profiles }
      t.references :specialization, type: :uuid, foreign_key: true
      t.references :service, type: :uuid, foreign_key: true
      t.timestamps
    end
    add_index :posts, :slug, unique: true
    add_index :posts, %i[kind status published_at]
  end
end
