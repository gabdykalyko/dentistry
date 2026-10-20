# frozen_string_literal: true

module Clinics
  module Services
    # "We fill it in for you" (docs/supply.md): staff put a clinic's people on
    # the site from the panel after a call, and each of them then signs in with
    # a code to the phone given here.
    #
    # The person is found or created by phone like a patient from a booking —
    # a password nobody has seen, so the way in is the one-time code. As the
    # clinic's admin they manage it; as a dentist they get an approved profile
    # (a staff member has just checked them) and an active membership confirmed
    # on both sides. Everything is found-or-created, so running it twice, or
    # adding the dentist role to an owner later, changes nothing that exists.
    class StaffOnboarding
      ROLES = %w[admin dentist both].freeze

      Result = Data.define(:user, :clinic_admin, :membership)

      def initialize(clinic:, phone:, first_name:, role:, by:, last_name: nil)
        raise ArgumentError, "unknown role #{role}" unless ROLES.include?(role)

        @clinic = clinic
        @phone = phone
        @first_name = first_name.to_s.strip
        @last_name = last_name.to_s.strip.presence
        @role = role
        @by = by
      end

      def call
        ActiveRecord::Base.transaction do
          user = find_or_create_user
          Result.new(user:, clinic_admin: (make_admin(user) if role != 'dentist'),
                     membership: (make_dentist(user) if role != 'admin'))
        end
      end

      private

      attr_reader :clinic, :phone, :first_name, :last_name, :role, :by

      def find_or_create_user
        user = User.find_or_create_patient_by_phone!(phone:, name: first_name)
        user.update!(last_name:) if last_name && user.last_name.blank?
        user
      end

      def make_admin(user)
        ClinicAdmin.find_or_initialize_by(clinic:, user:).tap do |admin|
          admin.update!(status: :active, invited_by: admin.invited_by || by, invited_at: admin.invited_at || Time.current,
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
