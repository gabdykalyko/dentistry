# frozen_string_literal: true

# «Написать в WhatsApp»: a wa.me link with the first message already typed, so
# the clinic knows who is being asked about and where the patient came from.
# Booking itself stays a request through the site; this is the other way in
# for people who would rather just write. No number, no link: callers hide the
# button when these return nil.
module WhatsappHelper
  def whatsapp_url(number, message)
    return nil if number.blank?

    "https://wa.me/#{number.delete('+')}?text=#{ERB::Util.url_encode(message)}"
  end

  # +77011234567 → "+7 701 123 45 67": a stored number read the way people
  # write it. Anything not in the stored shape is shown as it is.
  def whatsapp_display(number)
    digits = number.to_s.match(/\A\+7(\d{3})(\d{3})(\d{2})(\d{2})\z/)
    digits ? "+7 #{digits.captures.join(' ')}" : number
  end

  def clinic_whatsapp_url(clinic)
    whatsapp_url(clinic.whatsapp, t('whatsapp.message.clinic', clinic: clinic.bare_name))
  end

  # The dentist's own number when they gave one, otherwise the first of their
  # clinics that has one. The message names the dentist and the clinic.
  def dentist_whatsapp_url(dentist, clinics)
    name = dentist.user.full_name
    if dentist.whatsapp.present?
      clinic = clinics.first
      message = if clinic
                  t('whatsapp.message.dentist_at', dentist: name, clinic: clinic.bare_name)
                else
                  t('whatsapp.message.dentist', dentist: name)
                end
      return whatsapp_url(dentist.whatsapp, message)
    end

    clinic = clinics.find { |candidate| candidate.whatsapp.present? }
    whatsapp_url(clinic.whatsapp, t('whatsapp.message.dentist_at', dentist: name, clinic: clinic.bare_name)) if clinic
  end

  # StomDoc's own number (SUPPORT_WHATSAPP), for clinics and dentists.
  def support_whatsapp_url(message)
    whatsapp_url(WhatsappContact.normalize(ENV.fetch('SUPPORT_WHATSAPP', nil)), message)
  end

  # For the booking dialog: the same message, for one dentist at one clinic.
  def booking_whatsapp_url(dentist, clinic)
    number = dentist.whatsapp.presence || clinic.whatsapp
    whatsapp_url(number, t('whatsapp.message.dentist_at', dentist: dentist.user.full_name, clinic: clinic.bare_name))
  end
end
