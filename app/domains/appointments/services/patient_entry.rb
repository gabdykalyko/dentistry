# frozen_string_literal: true

module Appointments
  module Services
    # The clinic writes in a patient who called, wrote or came: a phone, a name
    # and how long. Confirmed at once, since the clinic itself says so, and the
    # time is gone from online booking with the same save.
    #
    # Real people's names and phones may be stored only on a server in
    # Kazakhstan, so all of it is off until PATIENT_ENTRY=on says the server is
    # there; on the test site (DEMO_DATA=on) it works for demo clinics only.
    class PatientEntry
      Result = Data.define(:appointment, :errors) do
        def success? = errors.empty?
      end

      NAME_MAX = 100

      def self.allowed?(clinic)
        return false unless Rails.configuration.x.patient_entry

        !Rails.configuration.x.demo_data || DemoRecord.clinic?(clinic)
      end

      # `membership`: the doctor at this clinic; `user` must manage the clinic
      # (a doctor's membership gives no right to its patients).
      def initialize(user:, membership:)
        @user = user
        @membership = membership
      end

      def call(starts_at:, minutes:, name:, phone:, service_id: nil)
        return failure(:not_allowed) unless allowed?
        return failure(:invalid_time) unless sound_time?(starts_at)
        return failure(:day_off) if OpenTimes.new(@membership, starts_at.to_date).day_off?

        save(Appointment.new(dentist_profile: @membership.dentist_profile, clinic: @membership.clinic, entered_by: @user,
                             requested_at: starts_at, scheduled_at: starts_at, duration_minutes: minutes, status: :confirmed,
                             guest_name: name.to_s.squish.first(NAME_MAX), guest_phone: phone,
                             service: @membership.dentist_profile.services.find_by(id: service_id)))
      end

      private

      def allowed?
        self.class.allowed?(@membership.clinic) && @user.can_manage_clinic?(@membership.clinic)
      end

      # Any time today: whoever came in the morning may be written in at noon.
      def sound_time?(time)
        time.present? && (time.min % 5).zero? && time.between?(Time.current.beginning_of_day, 1.year.from_now)
      end

      def save(appointment)
        saved = Appointment.transaction(requires_new: true) { appointment.save }
        return Result.new(appointment:, errors: []) if saved

        wrong = appointment.errors.attribute_names.map { |attribute| attribute == :requested_at ? :taken : attribute }
        Result.new(appointment:, errors: wrong)
      rescue ActiveRecord::ExclusionViolation, ActiveRecord::RecordNotUnique
        failure(:taken)
      end

      def failure(error) = Result.new(appointment: nil, errors: [error])
    end
  end
end
