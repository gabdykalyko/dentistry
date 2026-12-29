# frozen_string_literal: true

# Who made a case's photos and on what terms, for photos that are not the
# dentist's own (the demo's pairs from scientific articles). A dentist's own
# case has none, and no dentist can set it.
class AddSourceCreditToDentistCases < ActiveRecord::Migration[8.1]
  def change
    add_column :dentist_cases, :source_credit, :jsonb
  end
end
