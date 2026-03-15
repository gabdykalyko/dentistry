# frozen_string_literal: true

module Clinics
  module GQL
    module ClinicMemberships
      class MyResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          user = require_current_user!
          user.dentist_profile ? memberships_for_user(user) : memberships_for_managed_clinics(user)
        end

        private

        def base_scope
          ClinicMembership.includes(:clinic, dentist_profile: :user)
        end

        def memberships_for_user(user)
          base_scope
            .where(dentist_profile_id: user.dentist_profile&.id)
            .or(base_scope.where(clinic_id: managed_clinic_ids(user)))
            .order(created_at: :desc)
        end

        def memberships_for_managed_clinics(user)
          base_scope.where(clinic_id: managed_clinic_ids(user)).order(created_at: :desc)
        end

        def managed_clinic_ids(user)
          user.managed_clinics.select(:id)
        end
      end
    end
  end
end
