# frozen_string_literal: true

# Booking now creates a patient from a phone number and nothing else, so email
# stops being something every account must have. It was already optional in
# spirit — `User#email_required?` has returned false for Devise since the day
# people started signing in with a phone — but the column still said otherwise
# and forced a placeholder address on anyone we created.
#
# The unique index stays: Postgres lets a unique index hold any number of NULLs,
# so two accounts without an email do not collide while two with the same one
# still do.
class MakeUserEmailOptional < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :email, true
  end
end
