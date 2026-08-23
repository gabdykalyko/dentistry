# frozen_string_literal: true

class AddSlugsForLandingPages < ActiveRecord::Migration[8.1]
  def up
    add_column :specializations, :slug, :string
    add_column :services, :slug, :string
    add_column :clinics, :city_slug, :string

    backfill(:specializations, from: :name, to: :slug)
    backfill(:services, from: :name, to: :slug)
    backfill(:clinics, from: :city, to: :city_slug)

    change_column_null :specializations, :slug, false
    change_column_null :services, :slug, false
    change_column_null :clinics, :city_slug, false

    add_index :specializations, :slug, unique: true
    add_index :services, :slug, unique: true
    add_index :clinics, :city_slug
  end

  def down
    remove_column :specializations, :slug
    remove_column :services, :slug
    remove_column :clinics, :city_slug
  end

  private

  # Dictionary tables are tiny, so a row-by-row backfill is fine and keeps the
  # slugs identical to what the application would generate.
  def backfill(table, from:, to:)
    select_all("SELECT id, #{connection.quote_column_name(from)} AS source FROM #{table}").each do |row|
      execute(<<~SQL.squish)
        UPDATE #{table}
        SET #{connection.quote_column_name(to)} = #{connection.quote(Slug.call(row['source']))}
        WHERE id = #{connection.quote(row['id'])}
      SQL
    end
  end
end
