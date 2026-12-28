# frozen_string_literal: true

# One Kazakhstani number is stored one way (+7XXXXXXXXXX); anything else (two
# numbers, an extension) stays as typed.
module ClinicPhone
  extend ActiveSupport::Concern

  included do
    before_validation :normalize_phone
  end

  private

  def normalize_phone
    return unless phone.to_s.match?(/\A[\d\s()+-]+\z/)

    number = WhatsappContact.normalize(phone)
    self.phone = number if number&.match?(/\A\+77\d{9}\z/)
  end
end
