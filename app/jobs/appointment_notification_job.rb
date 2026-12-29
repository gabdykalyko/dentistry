# frozen_string_literal: true

# Carries a new request to the clinic, and the clinic's answer back to the
# patient. Off the request, because neither side should be able to slow down a
# booking by having a bad afternoon.
#
# It takes an id rather than the record: by the time this runs the appointment
# may have moved on, and the message should describe the row as it is now.
class AppointmentNotificationJob < ApplicationJob
  queue_as :default

  # More attempts than a one-time code gets: this message has no expiry, and a
  # clinic that never hears about a patient is the failure the whole product is
  # built to avoid.
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  # `was`: the time a moved visit used to be at.
  def perform(appointment_id:, audience:, was: nil)
    appointment = Appointment.find_by(id: appointment_id)
    return if appointment.nil?

    notifier = Appointments::Services::Notifier.new(appointment)

    case audience.to_sym
    when :clinic then notifier.notify_clinic
    when :patient then notifier.notify_patient
    when :patient_dentist_left then notifier.notify_patient_of_departure
    when :clinic_cancellation then notifier.notify_clinic_of_cancellation
    when :dentist_answer then notifier.notify_dentist_of_answer
    when :patient_moved then notifier.notify_patient_of_move(Time.zone.parse(was))
    when :dentist_moved then notifier.notify_dentist_of_move(Time.zone.parse(was))
    end
  end
end
