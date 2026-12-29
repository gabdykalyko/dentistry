# frozen_string_literal: true

# What the profile's booking form is told about each clinic.
module BookingHelper
  def booking_clinics(dentist, memberships, service: nil)
    memberships.map do |membership|
      clinic = membership.clinic
      { id: clinic.id, name: clinic.name, city: clinic.city,
        whatsappUrl: booking_whatsapp_url(dentist, clinic),
        freeTimes: (free_form_days(membership, service) if membership.bookable_hours.empty?) }.compact
    end
  end

  private

  def free_form_days(membership, service)
    Appointments::Services::FreeFormTimes.new(membership, minutes: membership.visit_minutes(service)).days
  end
end
