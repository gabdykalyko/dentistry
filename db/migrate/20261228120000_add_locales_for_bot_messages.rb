# frozen_string_literal: true

# The language the bot writes to a person in. Nullable, no default, no
# backfill: adding the columns does not rewrite or lock the tables.
class AddLocalesForBotMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :locale, :string
    add_column :telegram_logins, :locale, :string
  end
end
