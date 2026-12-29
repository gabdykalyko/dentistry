# frozen_string_literal: true

require Rails.root.join('lib/migrations/repeatable_index').to_s

class IndexAppointmentsOnService < ActiveRecord::Migration[8.1]
  include Migrations::RepeatableIndex

  disable_ddl_transaction!

  def up = add_index_again(:appointments, :service_id)
  def down = remove_index(:appointments, :service_id, algorithm: :concurrently, if_exists: true)
end
