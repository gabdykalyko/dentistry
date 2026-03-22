# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class IncomingResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          user = require_current_user!
          appointments = Appointment.includes(:clinic, :patient, dentist_profile: :user).recent_first

          clinic_scope = appointments.where(clinic_id: user.managed_clinics.select(:id))
          dentist_scope = if user.dentist_profile.present?
                            appointments.where(dentist_profile_id: user.dentist_profile.id)
                          else
                            Appointment.none
                          end

          Appointment
            .where(id: clinic_scope.select(:id))
            .or(Appointment.where(id: dentist_scope.select(:id)))
            .includes(:clinic, :patient, dentist_profile: :user)
            .recent_first
        end
      end
    end
  end
end
