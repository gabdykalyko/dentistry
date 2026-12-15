# frozen_string_literal: true

module Dentists
  module Services
    # "Я врач": create the signed-in person's dentist profile, or change what
    # patients read on it (years, about, specialisations). A new profile waits
    # for moderation; an edit of an existing one does not send it back. The app
    # (UpsertDentistProfile) and the site (Account::DoctorsController) call it.
    class ProfileUpsert
      Result = Data.define(:dentist_profile, :errors, :error_code) do
        def success? = error_code.nil? && errors.blank?
      end

      def initialize(user)
        @user = user
      end

      def call(bio:, years_of_experience:, specialization_ids:)
        ids = Array(specialization_ids).compact_blank.map(&:to_s)
        specializations = Specialization.where(id: ids)
        return failure(error_code: 'SPECIALIZATIONS_NOT_FOUND') if (ids - specializations.pluck(:id)).any?

        profile = build(bio:, years_of_experience:)
        return failure(dentist_profile: profile, errors: profile.errors) unless profile.save

        profile.specializations = specializations
        Result.new(dentist_profile: profile, errors: nil, error_code: nil)
      end

      private

      def build(bio:, years_of_experience:)
        profile = @user.dentist_profile || @user.build_dentist_profile(status: :pending)
        profile.assign_attributes(bio:, years_of_experience:, submitted_at: Time.current)
        profile.assign_attributes(reviewed_at: nil, reviewed_by: nil) if profile.new_record?
        profile
      end

      def failure(dentist_profile: nil, errors: nil, error_code: nil)
        Result.new(dentist_profile:, errors:, error_code:)
      end
    end
  end
end
