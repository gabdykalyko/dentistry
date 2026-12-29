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
        clinic_staff.each { |user| deliver(user) { |locale| clinic_text('new_request', locale) } }
        PushNotificationJob.perform_later(appointment_id: appointment.id)
      end

      # The patient called off their visit: whoever expects them must hear it.
      def notify_clinic_of_cancellation
        (clinic_staff - [appointment.patient]).each { |user| deliver(user) { |locale| clinic_text('cancelled', locale) } }
        PushNotificationJob.perform_later(appointment_id: appointment.id, event: 'cancelled')
      end

      # An admin turned a request down or called a visit off for the dentist.
      def notify_dentist_of_answer
        return unless appointment.rejected? || appointment.cancelled?

        event = "#{appointment.status}_by_clinic"
        deliver(appointment.dentist_profile.user) { |locale| clinic_text(event, locale) }
      end

      # The answer, or a cancellation, back to whoever is coming.
      def notify_patient
        return unless PATIENT_EVENTS.include?(appointment.status)

        deliver(appointment.patient) { |locale| patient_text(appointment.status, locale) }
      end

      def notify_patient_of_departure
        deliver(appointment.patient) { |locale| patient_text('dentist_left', locale) }
      end

      # The clinic moved the visit: both times, so nobody has to remember the old.
      def notify_patient_of_move(was)
        deliver(appointment.patient) { |locale| patient_text('moved', locale, was: long(was, locale)) }
      end

      def notify_dentist_of_move(was)
        deliver(appointment.dentist_profile.user) { |locale| clinic_text('moved_by_clinic', locale, was: long(was, locale)) }
      end

      # The day before (AppointmentReminderJob). The message carries the time and
      # the address, which is what someone needs on the way; the push says only
      # that there is a visit tomorrow, because a push goes through Expo's
      # servers and the details stay one tap away in the app.
      def remind_patient
        deliver(appointment.patient) { |locale| reminder_text(locale) }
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

      def deliver(user, &)
        Auth::Services::BotMessage.deliver(user, &)
      end

      def reminder_text(locale)
        I18n.t('notifications.patient.reminder',
               dentist: h(appointment.dentist_profile.user.full_name), clinic: h(appointment.clinic.bare_name),
               address: h(appointment.clinic.address),
               at: I18n.l(appointment.requested_at.in_time_zone, format: :hour, locale:),
               url: visits_url(locale), locale:)
      end

      def clinic_staff
        admins = User.where(id: appointment.clinic.clinic_admins.active.select(:user_id))
        [appointment.dentist_profile.user, *admins].uniq
      end

      # The name, linked to the patient's Telegram so the clinic can write to
      # them; escaped, because the message is HTML.
      def patient_link
        patient = appointment.patient
        name = h(patient.full_name)
        url = patient.telegram_url
        url ? %(<a href="#{h(url)}">#{name}</a>) : name
      end

      def h(text)
        ERB::Util.h(text)
      end

      def clinic_text(event, locale, **extra)
        # Whoever the clinic wrote in never agreed to be named to Telegram, whose
        # servers are abroad: the message has the time and a link to the visit.
        known = appointment.patient.present?
        I18n.t("notifications.#{known ? 'clinic' : 'clinic_unnamed'}.#{event}",
               patient: (patient_link if known), dentist: h(appointment.dentist_profile.user.full_name),
               clinic: h(appointment.clinic.bare_name),
               at: long(appointment.requested_at, locale),
               url: Auth::Services::BotMessage.site_url("/account/inbox/#{appointment.id}", locale:),
               locale:, **extra)
      end

      def patient_text(event, locale, **extra)
        I18n.t("notifications.patient.#{event}",
               dentist: h(appointment.dentist_profile.user.full_name), clinic: h(appointment.clinic.bare_name),
               at: long(appointment.requested_at, locale),
               url: visits_url(locale), locale:, **extra)
      end

      def long(time, locale) = I18n.l(time.in_time_zone, format: :long, locale:)

      def visits_url(locale)
        Auth::Services::BotMessage.site_url('/visits', locale:)
      end
    end
  end
end
