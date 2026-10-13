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
    # Messages are short on purpose — every segment is money — and they carry no
    # symptoms or comments, only what is needed to act.
    class Notifier
      # What each side is told about. A move to `completed` is bookkeeping the
      # clinic does after the visit, and nobody needs a text about it.
      PATIENT_EVENTS = %w[confirmed rejected cancelled].freeze

      def initialize(appointment)
        @appointment = appointment
      end

      # A new request: the clinic has to hear about this without being asked.
      # By SMS to the clinic's phone, and by push to the dentist's and the
      # clinic admins' phones where the app is signed in.
      def notify_clinic
        deliver(to: appointment.clinic.phone, text: clinic_text)
        PushNotificationJob.perform_later(appointment_id: appointment.id)
      end

      # The answer, or a cancellation, back to whoever is coming.
      def notify_patient
        return unless PATIENT_EVENTS.include?(appointment.status)

        deliver(to: patient_phone, text: patient_text)
      end

      private

      attr_reader :appointment

      def deliver(to:, text:)
        return if to.blank?

        SmsDeliveryJob.perform_later(phone: to, text: text)
      end

      def patient_phone
        appointment.guest_phone.presence || appointment.patient&.phone
      end

      def patient_name
        appointment.guest_name.presence || appointment.patient&.full_name
      end

      # Russian: the language a patient reads the site in is not stored on the
      # record, and Russian is what the default locale is. Worth revisiting when
      # there is somewhere to keep a preference.
      def clinic_text
        I18n.t('notifications.clinic.new_request',
               patient: patient_name, phone: patient_phone, dentist: appointment.dentist_profile.user.full_name,
               at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale: :ru),
               locale: :ru)
      end

      def patient_text
        I18n.t("notifications.patient.#{appointment.status}",
               dentist: appointment.dentist_profile.user.full_name, clinic: appointment.clinic.name,
               at: I18n.l(appointment.requested_at.in_time_zone, format: :long, locale: :ru),
               locale: :ru)
      end
    end
  end
end
