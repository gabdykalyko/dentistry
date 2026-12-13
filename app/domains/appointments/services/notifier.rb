# frozen_string_literal: true

module Appointments
  module Services
    # Telling the other side that something happened.
    #
    # Until now a request was written to the database and that was the end of
    # it: the clinic learned about a patient only if somebody happened to open
    # the inbox, and the patient learned the answer only by asking again. A
    # marketplace that records an intention but never delivers it has not
    # connected anybody to anybody.
    #
    # Messages go through the Telegram bot (beta: no SMS) to whoever has signed
    # in with Telegram, and carry no symptoms or comments, only what is needed
    # to act. Someone without a Telegram on their account simply gets nothing.
    class Notifier
      # What each side is told about. A move to `completed` is bookkeeping the
      # clinic does after the visit, and nobody needs a text about it.
      PATIENT_EVENTS = %w[confirmed rejected cancelled].freeze

      def initialize(appointment)
        @appointment = appointment
      end

      # A new request: the clinic has to hear about this without being asked.
      # In Telegram to the dentist and the clinic's admins, and by push where
      # the app is signed in.
      def notify_clinic
        clinic_staff.each { |user| deliver(to: user, text: clinic_text) }
        PushNotificationJob.perform_later(appointment_id: appointment.id)
      end

      # The answer, or a cancellation, back to whoever is coming.
      def notify_patient
        return unless PATIENT_EVENTS.include?(appointment.status)

        deliver(to: appointment.patient, text: patient_text)
      end

      # The day before (AppointmentReminderJob). The message carries the time and
      # the address, which is what someone needs on the way; the push says only
      # that there is a visit tomorrow, because a push goes through Expo's
      # servers and the details stay one tap away in the app.
      def remind_patient
        deliver(to: appointment.patient, text: reminder_text)
        return if appointment.patient.nil?

        Auth::Services::PushSender.new.deliver([appointment.patient]) do |locale|
          Auth::Services::PushSender::Message.new(
            title: I18n.t('notifications.push.reminder.title', locale:),
            body: I18n.t('notifications.push.reminder.body', locale:),
            data: { url: '/visits' }
          )
        end
      rescue StandardError => e
        # The message is already on its way; a push service having a bad minute
        # must not stop the other reminders in this run.
        Rails.error.report(e, handled: true)
      end

      private

      attr_reader :appointment

      def reminder_text
        I18n.t('notifications.patient.reminder',
               dentist: h(appointment.dentist_profile.user.full_name), clinic: h(appointment.clinic.name),
               address: h(appointment.clinic.address),
               at: I18n.l(appointment.requested_at.in_time_zone, format: :hour, locale: :ru),
               locale: :ru)
      end

      def deliver(to:, text:)
        return if to&.telegram_id.blank?

        TelegramMessageJob.perform_later(chat_id: to.telegram_id, text:)
      end

      def clinic_staff
        admins = User.where(id: appointment.clinic.clinic_admins.active.select(:user_id))
        [appointment.dentist_profile.user, *admins].uniq
      end

      # The name, linked to the patient's Telegram so the clinic can write to
      # them; escaped, because the message is HTML.
      def patient_link
        patient = appointment.patient
        name = ERB::Util.h(patient&.full_name.presence || appointment.guest_name.to_s)
        url = patient&.telegram_url
        url ? %(<a href="#{ERB::Util.h(url)}">#{name}</a>) : name
      end

      def h(text)
        ERB::Util.h(text)
      end

      # Russian: the language a patient reads the site in is not stored on the
      # record, and Russian is what the default locale is. Worth revisiting when
      # there is somewhere to keep a preference.
      def clinic_text
        I18n.t('notifications.clinic.new_request',
               patient: patient_link, dentist: h(appointment.dentist_profile.user.full_name),
               at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale: :ru),
               locale: :ru)
      end

      def patient_text
        I18n.t("notifications.patient.#{appointment.status}",
               dentist: h(appointment.dentist_profile.user.full_name), clinic: h(appointment.clinic.name),
               at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale: :ru),
               locale: :ru)
      end
    end
  end
end
