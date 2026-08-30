# frozen_string_literal: true

# Devise's :recoverable is gone, so its two columns are dead weight — and the
# unique index on reset_password_token was a promise about a token nothing will
# ever issue again. Resetting a password now goes through a one-time code to the
# phone; see Auth::GQL::Users::ResetPasswordMutation.
class DropDeviseRecoverableColumns < ActiveRecord::Migration[8.1]
  def change
    remove_index :users, :reset_password_token, unique: true
    remove_column :users, :reset_password_token, :string
    remove_column :users, :reset_password_sent_at, :datetime
  end
end
