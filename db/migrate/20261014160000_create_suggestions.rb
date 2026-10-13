# frozen_string_literal: true

# "Знаете хорошего врача, которого здесь нет?" A patient's suggestion of a
# dentist or a clinic, for staff to follow up. It is also a supply channel: the
# people most likely to know a good dentist are their patients.
class CreateSuggestions < ActiveRecord::Migration[8.1]
  def change
    create_table :suggestions, id: :uuid do |t|
      t.string :dentist_name
      t.string :clinic_name
      t.string :city
      t.text :comment
      t.string :contact
      t.string :status, null: false, default: 'new'
      t.timestamps
    end
    add_index :suggestions, :status
  end
end
