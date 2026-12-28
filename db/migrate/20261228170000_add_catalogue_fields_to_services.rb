# frozen_string_literal: true

# Kazakh names, the everyday words patients search by and the order inside a
# category.
class AddCatalogueFieldsToServices < ActiveRecord::Migration[8.1]
  def change
    add_column :services, :name_kk, :string
    add_column :services, :keywords, :text
    add_column :services, :position, :integer, default: 0, null: false
    add_column :service_variants, :name_kk, :string
  end
end
