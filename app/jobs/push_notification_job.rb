# frozen_string_literal: true

# Tells the professionals behind a request on their phones that it arrived.
# Separate from the SMS so a retry of one never repeats the other.
class PushNotificationJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform(appointment_id:, event: 'new_request')
    appointment = Appointment.includes(:clinic, dentist_profile: :user).find_by(id: appointment_id)
    return if appointment.nil?

    recipients = [appointment.dentist_profile.user, *appointment.clinic.admins].uniq
    recipients -= [appointment.patient] if event == 'cancelled'
    Auth::Services::PushSender.new.deliver(recipients) { |locale| staff_message(appointment, locale, event) }
  end

  private

  # The time and the clinic, enough to know it matters; who and why only after
  # the tap.
  def staff_message(appointment, locale, event)
    Auth::Services::PushSender::Message.new(
      title: I18n.t("notifications.push.#{event}.title"),
      body: I18n.t("notifications.push.#{event}.body",
                   at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale:),
                   clinic: appointment.clinic.name),
      data: { appointmentId: appointment.id, url: "/request/#{appointment.id}" }
    )
  end
end
