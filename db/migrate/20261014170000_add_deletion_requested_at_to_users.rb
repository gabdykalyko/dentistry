# frozen_string_literal: true

# A professional's request to delete their account. Their account holds
# patients' requests and a clinic's data, so staff carry it out rather than a
# button; the app only starts it, as the stores require.
class AddDeletionRequestedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :deletion_requested_at, :datetime
    add_index :users, :deletion_requested_at
  end
end
