# frozen_string_literal: true

# A doctor's new public name waits here for a moderator (Auth::Services::NameChange).
# Three nullable columns: adding them does not rewrite or lock the table.
class AddPendingNameToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :pending_first_name, :string
    add_column :users, :pending_last_name, :string
    add_column :users, :name_requested_at, :datetime
  end
end
