# frozen_string_literal: true

module Auth
  module Services
    # Changing one's first and last name. A patient's changes at once. A doctor
    # whose profile is on the site is found and chosen by that name, so theirs
    # waits for a moderator (the old one stays public meanwhile).
    class NameChange
      MAX = 50

      def initialize(user)
        @user = user
      end

      # :saved, :requested (waits for a moderator) or :invalid.
      def call(first_name:, last_name:)
        first = first_name.to_s.squish
        last = last_name.to_s.squish.presence
        return :invalid if first.blank? || first.length > MAX || last.to_s.length > MAX
        return ask(first, last) if @user.dentist_profile&.approved? && [first, last] != [@user.first_name, @user.last_name]

        @user.update!(first_name: first, last_name: last, **User::NO_PENDING_NAME)
        :saved
      end

      private

      def ask(first, last)
        return :requested if [first, last] == [@user.pending_first_name, @user.pending_last_name]

        @user.update!(pending_first_name: first, pending_last_name: last, name_requested_at: Time.current)
        ModerationNoticeJob.perform_later(@user.dentist_profile, 'name_queued')
        :requested
      end
    end
  end
end
