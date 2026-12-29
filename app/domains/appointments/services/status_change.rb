# frozen_string_literal: true

module Appointments
  module Services
    # Confirm, reject, complete or cancel a request: who may do which, and from
    # which status. One place for the app (UpdateStatusMutation) and the site
    # (Account::InboxController, VisitsController), so neither can allow what
    # the other refuses.
    #
    # A manager (the dentist, or an admin of the clinic) gets the full table;
    # the patient may call off their own visit and nothing else: confirming or
    # completing it is the clinic's word, not theirs.
    class StatusChange
      ALLOWED_STATUSES = %w[confirmed rejected cancelled completed no_show].freeze
      PATIENT_STATUSES = %w[cancelled].freeze
      # A no-show can still turn out to have come, late.
      TRANSITIONS = { 'pending' => %w[confirmed rejected cancelled], 'confirmed' => %w[cancelled completed no_show],
                      'no_show' => %w[completed] }.freeze
      # What can only be known once the visit's time has come.
      AFTER_VISIT = %w[completed no_show].freeze

      NOT_FOUND = 'APPOINTMENT_NOT_FOUND'
      ACCESS_DENIED = 'APPOINTMENT_ACCESS_DENIED'
      INVALID_STATUS = 'INVALID_APPOINTMENT_STATUS'
      INVALID_TRANSITION = 'INVALID_APPOINTMENT_STATUS_TRANSITION'
      # «Приём состоялся» before its time would hand out a review for a visit
      # that has not happened; «не пришёл» would be a guess.
      NOT_YET = 'APPOINTMENT_NOT_YET_HAPPENED'

      Result = Data.define(:appointment, :error_code, :field, :errors) do
        def success? = error_code.nil? && errors.blank?
      end

      # What a manager can do next with a request in this status, in the order
      # the buttons go (the first is the main one).
      def self.next_for_manager(appointment)
        statuses = { 'pending' => %w[confirmed rejected], 'confirmed' => %w[completed no_show cancelled],
                     'no_show' => %w[completed] }.fetch(appointment.status, [])
        appointment.visit_time_passed? ? statuses : statuses - AFTER_VISIT
      end

      def self.manages?(user, appointment)
        user.can_manage_clinic?(appointment.clinic) || user.dentist_profile&.id == appointment.dentist_profile_id
      end

      # source: 'app' or 'web', for the funnel (AnalyticsEvent).
      def initialize(user:, appointment:, status:, source:)
        @user = user
        @appointment = appointment
        @status = status.to_s
        @source = source
      end

      def call
        return failure(NOT_FOUND, field: 'id') if @appointment.nil?

        allowed = allowed_statuses
        return failure(ACCESS_DENIED) if allowed.empty?
        return failure(INVALID_STATUS, field: 'status') unless allowed.include?(@status)

        # Re-read under a row lock: two admins, or a patient and the clinic, may
        # press at the same moment, and only the first answer counts.
        @appointment.with_lock { transition }
      end

      private

      def transition
        return failure(INVALID_TRANSITION, field: 'status') unless TRANSITIONS.fetch(@appointment.status, []).include?(@status)
        return failure(NOT_YET, field: 'status') if AFTER_VISIT.include?(@status) && !@appointment.visit_time_passed?

        apply
      end

      def apply
        @appointment.status = @status
        @appointment.cancelled_by_patient = @status == 'cancelled' && @appointment.patient_id == @user.id
        @appointment.responded_at = Time.current
        # The clinic answering for the dentist: the dentist hears it too.
        @appointment.answered_for_dentist = %w[rejected cancelled].include?(@status) && !@appointment.cancelled_by_patient &&
                                            @user.dentist_profile&.id != @appointment.dentist_profile_id
        @appointment.scheduled_at = @appointment.requested_at if @status == 'confirmed' && @appointment.scheduled_at.blank?
        return Result.new(appointment: nil, error_code: nil, field: nil, errors: @appointment.errors) unless @appointment.save

        track_answer
        Result.new(appointment: @appointment, error_code: nil, field: nil, errors: nil)
      end

      def allowed_statuses
        return ALLOWED_STATUSES if self.class.manages?(@user, @appointment)
        return PATIENT_STATUSES if @appointment.patient_id == @user.id

        []
      end

      # The clinic's answer, and how long the patient waited for it.
      def track_answer
        return unless @appointment.confirmed? || @appointment.rejected?

        AnalyticsEvent.track(:request_answered, source: @source, status: @appointment.status,
                                                hours: ((@appointment.responded_at - @appointment.created_at) / 1.hour).floor)
      end

      def failure(code, field: nil)
        Result.new(appointment: nil, error_code: code, field:, errors: nil)
      end
    end
  end
end
