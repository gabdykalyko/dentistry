# frozen_string_literal: true

module Appointments
  module GQL
    module Appointments
      class IncomingResolver < ::BaseResolver
        type [Type], null: false

        def resolve
          Appointment.incoming_for(require_current_user!).includes(:clinic, :patient, dentist_profile: :user).recent_first
        end
      end
    end
  end
end
