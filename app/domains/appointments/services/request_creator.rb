# frozen_string_literal: true

module Appointments
  module Services
    # Turning a proved phone and a chosen half hour into an appointment, and
    # into a patient when there is not one yet.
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

      def initialize(signed_in:, dentist_profile:, clinic:, requested_at:, comment: nil, patient_name: nil,
        patient_phone: nil)
        @signed_in = signed_in
        @dentist_profile = dentist_profile
        @clinic = clinic
        @requested_at = requested_at
        @comment = comment
        @patient_name = patient_name
        @patient_phone = patient_phone
      end

      def call
        appointment = nil

        ActiveRecord::Base.transaction do
          appointment = build(patient: signed_in || patient_from_phone)
          raise ActiveRecord::Rollback unless appointment.save

          # Every booking form says that booking accepts the terms and the
          # consent to processing, so the booking is where it is recorded.
          appointment.patient&.accept_terms!
        end

        Result.new(appointment:, conflict: false)
      rescue ActiveRecord::RecordNotUnique
        # Somebody else took this half hour between the availability check and
        # the insert. The partial unique index caught it.
        Result.new(appointment: nil, conflict: true)
      end

      private

      attr_reader :signed_in, :dentist_profile, :clinic, :requested_at, :comment, :patient_name, :patient_phone

      # Booking without an account still produces one. The phone is proved by
      # now, so this is the same person the code was sent to — and it is what
      # lets them sign in later, see their visits and review the appointment,
      # none of which a guest row could ever do.
      #
      # No name, no account: there is nothing to call the patient, and the
      # appointment's own validation says so more clearly than we could here.
      def patient_from_phone
        return nil if patient_phone.blank? || patient_name.blank?

        User.find_or_create_patient_by_phone!(phone: patient_phone, name: patient_name.strip)
      end

      def build(patient:)
        Appointment.new(
          patient:,
          dentist_profile:,
          clinic:,
          requested_at:,
          comment: comment.presence,
          guest_name: patient.present? ? nil : patient_name&.strip,
          guest_phone: patient.present? ? nil : patient_phone,
          status: :pending
        )
      end
    end
  end
end
