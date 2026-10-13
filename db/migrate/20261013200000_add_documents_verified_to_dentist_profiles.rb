# frozen_string_literal: true

# Approving a dentist says the profile is real. "Documents checked" says more:
# a moderator has seen the diploma and the specialist certificate. It is the
# cheapest trust signal a stranger can read, and it costs a moderator's time,
# not code.
class AddDocumentsVerifiedToDentistProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :dentist_profiles, :documents_verified_at, :datetime
    add_reference :dentist_profiles, :documents_verified_by, type: :uuid, foreign_key: { to_table: :users }
  end
end
