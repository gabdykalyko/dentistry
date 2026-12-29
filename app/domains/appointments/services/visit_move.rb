# frozen_string_literal: true

module Appointments
  module Services
    # The clinic moves a visit to another time, or changes how long it takes.
    # Whoever manages the visit may (StatusChange.manages?), outside the
    # doctor's hours too: the clinic knows. Never onto a day off or onto time
    # that is taken.
    #
    # Moving a request also answers it: the clinic named the time, so it is
    # confirmed, and the patient gets one message with the old time and the new.
    # They can still call it off.
    class VisitMove
      Result = Data.define(:appointment, :error) do
        def success? = error.nil?
      end

      # A visit moved to less than a day ahead has just been announced: the
      # reminder would only repeat it.
      REMIND_AHEAD = AppointmentReminderJob::AHEAD

      def initialize(user:, appointment:, starts_at:, minutes:)
        @user = user
        @appointment = appointment
        @at = starts_at
        @minutes = minutes
      end

      def call
        return failure(:access_denied) unless StatusChange.manages?(@user, @appointment)

        # Re-read under a lock: the patient may be calling it off right now.
        @appointment.with_lock { move }
      rescue ActiveRecord::ExclusionViolation, ActiveRecord::RecordNotUnique
        failure(:taken)
      end

      private

      def move
        return failure(:closed) unless @appointment.pending? || @appointment.confirmed?
        return failure(:invalid_time) unless sound_time?
        return failure(:day_off) if day_off?

        @appointment.duration_minutes = @minutes
        announce if @appointment.requested_at != @at
        @appointment.save ? Result.new(appointment: @appointment, error: nil) : failure(:taken)
      end

      def announce
        @appointment.moved_from = @appointment.requested_at
        @appointment.moved_for_dentist = @user.dentist_profile&.id != @appointment.dentist_profile_id
        @appointment.assign_attributes(requested_at: @at, scheduled_at: @at, status: :confirmed, responded_at: Time.current,
                                       reminded_at: (Time.current if @at <= REMIND_AHEAD.from_now))
      end

      # The half hour under way still counts as now. A length alone may change
      # whenever the visit is.
      def sound_time?
        return false if @at.nil? || (@at.min % Appointment::DEFAULT_MINUTES != 0 && @at != @appointment.requested_at)

        @at == @appointment.requested_at || @at.between?(Appointment::DEFAULT_MINUTES.minutes.ago, 1.year.from_now)
      end

      def day_off?
        return false if @at == @appointment.requested_at

        DayOff.where(dentist_profile_id: @appointment.dentist_profile_id).at_clinic(@appointment.clinic_id)
              .covering([@at.to_date]).exists?
      end

      def failure(error) = Result.new(appointment: nil, error:)
    end
  end
end
