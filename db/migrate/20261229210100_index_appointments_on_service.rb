# frozen_string_literal: true

class IndexAppointmentsOnService < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :appointments, :service_id, algorithm: :concurrently
  end
end
