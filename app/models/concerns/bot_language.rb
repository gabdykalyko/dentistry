# frozen_string_literal: true

# The language the bot writes to a person in (users.locale): the one they use
# the site or the app in.
module BotLanguage
  extend ActiveSupport::Concern

  # The language the bot writes to them in: the one they use the site in.
  def message_locale
    locale == 'kk' ? :kk : :ru
  end

  # Remembered when the person signs in or opens their cabinet.
  def remember_locale!(value)
    value = value.to_s
    return unless %w[ru kk].include?(value) && value != locale

    update_column(:locale, value) # rubocop:disable Rails/SkipsModelValidations
  end
end
