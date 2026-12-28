# frozen_string_literal: true

# Why a moderator turned a clinic down, in their words, for the clinic to read.
class AddRejectionReasonToClinics < ActiveRecord::Migration[8.1]
  def change
    add_column :clinics, :rejection_reason, :text
  end
end
