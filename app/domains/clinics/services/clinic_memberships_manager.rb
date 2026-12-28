# frozen_string_literal: true

module Clinics
  module Services
    class ClinicMembershipsManager
      Result = Struct.new(:clinic_membership, :error_code, keyword_init: true) do
        def success?
          error_code.nil?
        end
      end

      ALREADY_ON_TEAM = 'CLINIC_MEMBERSHIP_ALREADY_EXISTS'

      # Asking while the other side already asked is the answer to it. A working
      # membership is never turned back into a request: that would take the
      # dentist off the team and close their visits.
      def request(clinic:, dentist_profile:)
        membership = find_or_initialize_membership(clinic:, dentist_profile:)
        return failure(ALREADY_ON_TEAM) if membership.active?
        return respond_as_dentist(membership:, approve: true) if membership.pending_dentist?

        membership.assign_attributes(status: :pending_clinic, confirmed_by_dentist_at: Time.current,
                                     confirmed_by_clinic_at: nil)
        persist(membership)
      end

      def invite(clinic:, dentist_profile:)
        membership = find_or_initialize_membership(clinic:, dentist_profile:)
        return failure(ALREADY_ON_TEAM) if membership.active?
        # A new record is pending_clinic by default: only a saved one is a request.
        return respond_as_clinic(membership:, approve: true) if membership.persisted? && membership.pending_clinic?

        membership.assign_attributes(status: :pending_dentist, confirmed_by_clinic_at: Time.current,
                                     confirmed_by_dentist_at: nil)
        persist(membership)
      end

      # The answer to whichever side is waiting: an invited dentist answers the
      # clinic, a clinic's admin answers a dentist who asked to join. Anyone
      # else is refused. The app (RespondMutation) and the site both call it.
      def respond(user:, membership:, approve:)
        if membership.pending_dentist? && user.dentist_profile&.id == membership.dentist_profile_id
          return respond_as_dentist(membership:, approve:)
        end
        return respond_as_clinic(membership:, approve:) if membership.pending_clinic? && user.can_manage_clinic?(membership.clinic)

        failure('CLINIC_MEMBERSHIP_ACCESS_DENIED')
      end

      def respond_as_dentist(membership:, approve:)
        return failure('CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING') unless membership.pending_dentist?

        approve ? membership.confirm_by_dentist! : membership.update!(status: :rejected)
        success(membership.reload)
      end

      def respond_as_clinic(membership:, approve:)
        return failure('CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING') unless membership.pending_clinic?

        approve ? membership.confirm_by_clinic! : membership.update!(status: :rejected)
        success(membership.reload)
      end

      def remove(membership:)
        membership.destroy!
        success(nil)
      end

      # Taking a doctor off the clinic's team, by one of its admins. The app
      # (RemoveClinicMembership) and the site both call it.
      def dismiss(user:, membership:)
        return failure('CLINIC_MEMBERSHIP_NOT_FOUND') if membership.nil?
        return failure('CLINIC_MEMBERSHIP_ACCESS_DENIED') unless user.can_manage_clinic?(membership.clinic)

        remove(membership:)
      end

      private

      def find_or_initialize_membership(clinic:, dentist_profile:)
        ClinicMembership.find_or_initialize_by(clinic:, dentist_profile:)
      end

      def persist(membership)
        return success(membership) if membership.save

        failure('VALIDATION_ERROR')
      end

      def success(clinic_membership)
        Result.new(clinic_membership:)
      end

      def failure(error_code)
        Result.new(error_code:)
      end
    end
  end
end
