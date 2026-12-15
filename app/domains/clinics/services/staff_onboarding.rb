# frozen_string_literal: true

module Clinics
  module Services
    # "We fill it in for you" (docs/supply.md): staff put a clinic's people on
    # the site from the panel after a call. The person is made here with no way
    # in yet, and the result carries an invite (TelegramLogin, a week long):
    # staff send its t.me link, and whoever opens it in Telegram becomes that
    # person (Auth::Services::TelegramUpdate). As the clinic's admin they manage
    # it; as a dentist they get an approved profile (a staff member has just
    # checked them) and an active membership confirmed on both sides.
    class StaffOnboarding
      ROLES = %w[admin dentist both].freeze

      Result = Data.define(:user, :clinic_admin, :membership, :invite)

      def initialize(clinic:, first_name:, role:, by:, last_name: nil)
        raise ArgumentError, "unknown role #{role}" unless ROLES.include?(role)

        @clinic = clinic
        @first_name = first_name.to_s.strip
        @last_name = last_name.to_s.strip.presence
        @role = role
        @by = by
      end

      def call
        ActiveRecord::Base.transaction do
          user = User.create!(first_name:, last_name:, password: Devise.friendly_token(32))
          Result.new(user:, clinic_admin: (make_admin(user) if role != 'dentist'),
                     membership: (make_dentist(user) if role != 'admin'), invite: TelegramLogin.invite!(user))
        end
      end

      private

      attr_reader :clinic, :first_name, :last_name, :role, :by

      def make_admin(user)
        # The clinic's first person becomes its owner; later ones are admins.
        role = clinic.clinic_admins.owners.exists? ? :admin : :owner
        ClinicAdmin.where.not(status: :removed).find_or_initialize_by(clinic:, user:).tap do |admin|
          admin.update!(status: :active, role: admin.persisted? ? admin.role : role,
                        invited_by: admin.invited_by || by, invited_at: admin.invited_at || Time.current,
                        accepted_at: admin.accepted_at || Time.current)
        end
      end

      def make_dentist(user)
        now = Time.current
        profile = user.dentist_profile || user.create_dentist_profile!(status: :approved, submitted_at: now,
                                                                       reviewed_at: now, reviewed_by: by)
        ClinicMembership.find_or_initialize_by(clinic:, dentist_profile: profile).tap do |membership|
          membership.update!(status: :active, confirmed_by_clinic_at: membership.confirmed_by_clinic_at || now,
                             confirmed_by_dentist_at: membership.confirmed_by_dentist_at || now)
        end
      end
    end
  end
end
