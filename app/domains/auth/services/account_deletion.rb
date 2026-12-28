# frozen_string_literal: true

module Auth
  module Services
    # Deleting an account from the app, as both stores require.
    #
    # A patient's account goes at once:
    # - upcoming visits are cancelled, so the clinic stops expecting them;
    # - past visits stay in the clinic's records with the name, the phone and
    #   the patient's comment removed (a comment is free text: symptoms, often
    #   a name or a number);
    # - the patient's reviews go, and the ratings they fed are recomputed;
    # - reports they filed stay with the moderator, with no author.
    #
    # A dentist's or clinic admin's account holds patients' requests and a
    # clinic's data, and a moderator's or admin's signs decisions, so none of
    # them is deleted by a button: the request is recorded and staff carry it
    # out.
    class AccountDeletion
      ANONYMOUS = 'Пациент удалил аккаунт'
      UPCOMING = %w[pending confirmed].freeze

      Result = Data.define(:outcome) do
        def deleted? = outcome == :deleted
        def requested? = outcome == :requested
      end

      def initialize(user)
        @user = user
      end

      def call
        return request_by_staff if by_staff?

        User.transaction do
          # Asked again under a lock on the account: a dentist profile, a clinic
          # seat or a booking made a moment ago references this row, and its
          # insert either finished first (then this is a professional's account
          # after all) or waits until the account is gone (and fails).
          @user.lock!
          next request_by_staff if by_staff?

          cancel_upcoming
          anonymise_past
          CaseReport.where(reporter: @user).update_all(reporter_id: nil) # rubocop:disable Rails/SkipsModelValidations
          ReviewReport.where(reporter: @user).update_all(reporter_id: nil) # rubocop:disable Rails/SkipsModelValidations
          # A former clinic admin's seat goes with them; the seats of the people
          # they invited stay, without the inviter.
          ClinicAdmin.where(invited_by: @user).where.not(user: @user)
                     .update_all(invited_by_id: nil) # rubocop:disable Rails/SkipsModelValidations
          @user.reviews.destroy_all
          @user.destroy!
          Result.new(outcome: :deleted)
        end
      end

      # A dentist's, a clinic admin's or a staff member's account: deleted by
      # staff, on request. Staff have signed moderation decisions that keep
      # their name, so theirs is not a button either.
      def by_staff?
        @user.moderator? || @user.admin? || @user.dentist_profile.present? || @user.clinic_admins.active.exists?
      end

      private

      def request_by_staff
        @user.update!(deletion_requested_at: Time.current)
        Result.new(outcome: :requested)
      end

      def cancel_upcoming
        @user.appointments.where(status: UPCOMING).where(requested_at: Time.current..).find_each do |appointment|
          appointment.cancelled_by_patient = true
          appointment.update!(status: :cancelled, responded_at: Time.current)
        end
      end

      # The clinic keeps that a visit happened; who it was, and what they wrote,
      # goes. Written past validations, which insist on a name and a phone for a
      # patientless row.
      def anonymise_past
        @user.appointments.update_all(patient_id: nil, guest_name: ANONYMOUS, guest_phone: nil, comment: nil) # rubocop:disable Rails/SkipsModelValidations
      end
    end
  end
end
