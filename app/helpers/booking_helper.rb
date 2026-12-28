# frozen_string_literal: true

# What the profile's booking form is told about each clinic.
module BookingHelper
  def booking_clinics(dentist, memberships)
    memberships.map do |membership|
      clinic = membership.clinic
      { id: clinic.id, name: clinic.name, city: clinic.city,
        whatsappUrl: booking_whatsapp_url(dentist, clinic),
        freeTimes: (Appointments::Services::FreeFormTimes.new(dentist.id).days if membership.bookable_hours.empty?) }.compact
    end
  end
end
