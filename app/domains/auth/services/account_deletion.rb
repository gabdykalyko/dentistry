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
    # clinic's data, so it is not deleted by a button: the request is recorded
    # and staff carry it out.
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
          cancel_upcoming
          anonymise_past
          CaseReport.where(reporter: @user).update_all(reporter_id: nil) # rubocop:disable Rails/SkipsModelValidations
          ReviewReport.where(reporter: @user).update_all(reporter_id: nil) # rubocop:disable Rails/SkipsModelValidations
          @user.reviews.destroy_all
          @user.destroy!
        end
        Result.new(outcome: :deleted)
      end

      # A dentist's or a clinic admin's account: deleted by staff, on request.
      def by_staff?
        @user.dentist_profile.present? || @user.clinic_admins.active.exists?
      end

      private

      def request_by_staff
        @user.update!(deletion_requested_at: Time.current)
        Result.new(outcome: :requested)
      end

      def cancel_upcoming
        @user.appointments.where(status: UPCOMING).where(requested_at: Time.current..).find_each do |appointment|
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
