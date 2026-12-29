# frozen_string_literal: true

module Migrations
  # For migrations outside a transaction (concurrent indexes): what was done
  # before a failure stays done, so every step must be safe to run again. An
  # index whose concurrent build was interrupted exists but is not used and
  # blocks a second attempt by its name; it is dropped and built anew.
  module RepeatableIndex
    def add_index_again(table, columns, **options)
      name = options[:name] || index_name(table, columns)
      remove_index table, name:, algorithm: :concurrently, if_exists: true if unfinished_index?(name)
      add_index table, columns, name:, algorithm: :concurrently, if_not_exists: true, **options.except(:name)
    end

    def unfinished_index?(name)
      select_value(<<~SQL.squish).present?
        SELECT 1 FROM pg_index JOIN pg_class ON pg_class.oid = pg_index.indexrelid
        WHERE pg_class.relname = #{quote(name)} AND NOT pg_index.indisvalid
      SQL
    end
  end
end
