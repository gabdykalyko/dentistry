# frozen_string_literal: true

# A speciality's Kazakh name, as procedures already have one (services.name_kk).
class AddNameKkToSpecializations < ActiveRecord::Migration[8.1]
  def change
    add_column :specializations, :name_kk, :string
  end
end
