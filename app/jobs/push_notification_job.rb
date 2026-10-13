# frozen_string_literal: true

# Tells the professionals behind a request on their phones that it arrived.
# Separate from the SMS so a retry of one never repeats the other.
class PushNotificationJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform(appointment_id:)
    appointment = Appointment.includes(:clinic, dentist_profile: :user).find_by(id: appointment_id)
    return if appointment.nil?

    recipients = [appointment.dentist_profile.user, *appointment.clinic.clinic_admins.map(&:user)].uniq
    Auth::Services::PushSender.new.deliver(recipients) { |locale| new_request_message(appointment, locale) }
  end

  private

  # The time and the clinic, enough to know it matters; who and why only after
  # the tap.
  def new_request_message(appointment, locale)
    Auth::Services::PushSender::Message.new(
      title: I18n.t('notifications.push.new_request.title'),
      body: I18n.t('notifications.push.new_request.body',
                   at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale:),
                   clinic: appointment.clinic.name),
      data: { appointmentId: appointment.id, url: "/request/#{appointment.id}" }
    )
  end
end
