# frozen_string_literal: true

# Whether the bot must be told the code the sign-in screen shows before it
# confirms (TelegramLogin#code). Logins already waiting keep the plain button.
class AddMatchCodeToTelegramLogins < ActiveRecord::Migration[8.1]
  def change
    add_column :telegram_logins, :match_code, :boolean, null: false, default: false
  end
end
