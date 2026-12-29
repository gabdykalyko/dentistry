# frozen_string_literal: true

module Appointments
  module Services
    # Turning a signed-in patient and a chosen half hour into an appointment.
    #
    # This lived in the mutation until the mutation outgrew it. What it holds is
    # genuinely business logic rather than API plumbing: who the patient is, that
    # the account and the appointment are made together or not at all, and what
    # happens when somebody else takes the slot in between.
    class RequestCreator
      Result = Struct.new(:appointment, :conflict, keyword_init: true) do
        def success?
          !conflict && appointment&.persisted?
        end

        def conflict?
          conflict.present?
        end
      end

      def initialize(signed_in:, dentist_profile:, clinic:, requested_at:, comment: nil, service: nil)
        @signed_in = signed_in
        @dentist_profile = dentist_profile
        @clinic = clinic
        @requested_at = requested_at
        @comment = comment
        @service = service
      end

      def call
        appointment = nil

        ActiveRecord::Base.transaction do
          appointment = build(patient: signed_in)
          raise ActiveRecord::Rollback unless appointment.save

          # Every booking form says that booking accepts the terms and the
          # consent to processing, so the booking is where it is recorded.
          appointment.patient&.accept_terms!
        end

        Result.new(appointment:, conflict: false)
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::ExclusionViolation
        taken
      end

      private

      # Somebody else took this time between the availability check and the
      # insert, here or at another clinic: the database caught it.
      def taken
        Result.new(appointment: nil, conflict: true)
      end

      attr_reader :signed_in, :dentist_profile, :clinic, :requested_at, :comment, :service

      # The clinic's length for this procedure, never the patient's.
      def minutes
        dentist_profile.clinic_memberships.active.find_by(clinic:)&.visit_minutes(service) || VisitLength::DEFAULT
      end

      def build(patient:)
        Appointment.new(
          patient:,
          dentist_profile:,
          clinic:,
          requested_at:,
          comment: comment.presence,
          service:,
          duration_minutes: minutes,
          status: :pending
        )
      end
    end
  end
end
