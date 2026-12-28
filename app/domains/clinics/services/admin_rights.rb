# frozen_string_literal: true

module Clinics
  module Services
    # Granting and taking away the right to run a clinic (docs/decisions.md,
    # «Права на клинику»). An owner or admin issues an invitation link (tied,
    # if they like, to one Telegram @username, who then also gets it from the
    # bot); the invitee opens it signed in and accepts; an owner takes admins
    # off and can make one an owner. Every step is checked in ClinicPolicy and
    # recorded: who invited and when on the seat, who removed and when on the
    # removed seat, who revoked an invitation on the invitation.
    #
    # Doctors joining a clinic's team are a different thing
    # (ClinicMembershipsManager) and give no rights over the clinic.
    class AdminRights
      Result = Data.define(:invitation, :admin, :error_code) do
        def initialize(invitation: nil, admin: nil, error_code: nil) = super
        def success? = error_code.nil?
      end

      def initialize(user)
        @user = user
      end

      # `link` turns the invitation's secret into the address to open.
      def invite(clinic:, telegram_username: nil, link: nil)
        return failure('CLINIC_NOT_FOUND') if clinic.nil?
        return failure('CLINIC_ACCESS_DENIED') unless policy(clinic).invite_admin?

        invitation = ClinicAdminInvitation.new(telegram_username:)
        invitation.validate
        return failure('INVALID_TELEGRAM_USERNAME') if invitation.errors.include?(:telegram_username)

        invitation = ClinicAdminInvitation.issue!(clinic:, by: user, telegram_username: invitation.telegram_username)
        tell_invitee(invitation, link.call(invitation.token)) if link
        Result.new(invitation:)
      end

      def accept(token)
        invitation = ClinicAdminInvitation.for_token(token)
        return failure('INVITATION_NOT_FOUND') if invitation.nil?

        invitation.with_lock do
          problem = refusal(invitation)
          next failure(problem) if problem

          existing = ClinicAdmin.active.find_by(clinic: invitation.clinic, user:)
          next Result.new(invitation:, admin: existing) if existing

          seat = ClinicAdmin.where.not(status: :removed).find_or_initialize_by(clinic: invitation.clinic, user:)
          seat.update!(role: :admin, status: :active, invited_by: invitation.created_by,
                       invited_at: invitation.created_at, accepted_at: Time.current)
          spend(invitation)
          Result.new(invitation:, admin: seat)
        end
      end

      # The invitee says no: an invitation meant for them is closed. A link
      # for anyone is left as it is, for whoever it was really meant for.
      def decline(token)
        invitation = ClinicAdminInvitation.for_token(token)
        return failure('INVITATION_NOT_FOUND') if invitation.nil?
        return failure(refusal(invitation)) if refusal(invitation)

        invitation.update!(revoked_at: Time.current, revoked_by: user) if invitation.telegram_username
        Result.new(invitation:)
      end

      def revoke_invitation(invitation)
        return failure('INVITATION_NOT_FOUND') if invitation.nil?
        return failure('CLINIC_ACCESS_DENIED') unless policy(invitation.clinic).revoke_invitation?(invitation)

        invitation.update!(revoked_at: Time.current, revoked_by: user)
        Result.new(invitation:)
      end

      # Taking an admin off, or leaving. Under a lock on the clinic, so two
      # owners leaving at once cannot leave it with none.
      def remove(admin)
        return failure('ADMIN_NOT_FOUND') if admin.nil?

        admin.clinic.with_lock do
          admin.reload
          next failure(removal_refusal(admin)) unless policy(admin.clinic).remove_admin?(admin)

          admin.update!(status: :removed, removed_at: Time.current, removed_by: user)
          revoke_invitations_by(admin)
          TeamNoticeJob.perform_later(admin.user_id == user.id ? 'admin_left' : 'admin_removed', admin.clinic, admin.user)
          Result.new(admin:)
        end
      end

      def make_owner(admin)
        return failure('ADMIN_NOT_FOUND') if admin.nil?
        return failure('CLINIC_ACCESS_DENIED') unless policy(admin.clinic).make_owner?(admin)

        admin.update!(role: :owner)
        Result.new(admin:)
      end

      private

      attr_reader :user

      def spend(invitation)
        invitation.update!(accepted_at: Time.current, accepted_by: user)
        TeamNoticeJob.perform_later('admin_joined', invitation.clinic, user)
      end

      def policy(clinic) = ClinicPolicy.new(user, clinic)

      # The only owner leaving is told why, rather than "not allowed".
      def removal_refusal(admin)
        admin.role_owner? && admin.user_id == user.id && admin.active? ? 'LAST_OWNER' : 'CLINIC_ACCESS_DENIED'
      end

      # Whoever is taken off (or leaves) takes their unused links with them:
      # otherwise a link made beforehand would let them, or anyone they gave it
      # to, straight back in.
      def revoke_invitations_by(admin)
        admin.clinic.clinic_admin_invitations.open.where(created_by_id: admin.user_id)
             .update_all(revoked_at: Time.current, revoked_by_id: user.id) # rubocop:disable Rails/SkipsModelValidations
      end

      def refusal(invitation)
        return 'INVITATION_USED' if invitation.closed?
        return 'INVITATION_EXPIRED' if invitation.expired?

        'INVITATION_NOT_FOR_YOU' unless invitation.meant_for?(user)
      end

      # The bot can write to anyone who has signed in (everyone signs in
      # through it), so an invitation by @username also arrives there.
      def tell_invitee(invitation, url)
        return if invitation.telegram_username.nil?

        invitee = User.where('lower(telegram_username) = ?', invitation.telegram_username.downcase)
                      .where.not(telegram_id: nil).first
        return if invitee.nil?

        Auth::Services::BotMessage.deliver(invitee) do |locale|
          link = locale == :kk ? url.sub(%r{(?<=[^/])/(?!/|kk/)}, '/kk/') : url
          I18n.t('notifications.clinic_admin.invited', clinic: ERB::Util.h(invitation.clinic.bare_name),
                                                       by: ERB::Util.h(user.full_name), url: ERB::Util.h(link), locale:)
        end
      end

      def failure(code) = Result.new(error_code: code)
    end
  end
end
