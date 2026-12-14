# frozen_string_literal: true

# A WhatsApp number on a clinic or a dentist: how people in Almaty actually
# talk to a clinic. Typed by hand in the panel or the clinic's form, so it is
# normalised to +7XXXXXXXXXX ("8 701 123 45 67", "+7 (701) 123-45-67" and
# "77011234567" are all the same number) and refused otherwise. Empty means
# no button.
module WhatsappContact
  extend ActiveSupport::Concern

  FORMAT = /\A\+7\d{10}\z/

  included do
    before_validation :normalize_whatsapp
    validates :whatsapp, format: { with: FORMAT, message: :invalid_whatsapp }, allow_blank: true
  end

  def self.normalize(value)
    digits = value.to_s.gsub(/\D/, '')
    return nil if digits.empty?

    digits = "7#{digits.delete_prefix('8')}" if digits.length == 11 && digits.start_with?('8')
    digits = "7#{digits}" if digits.length == 10
    "+#{digits}"
  end

  private

  def normalize_whatsapp
    self.whatsapp = WhatsappContact.normalize(whatsapp)
  end
end
