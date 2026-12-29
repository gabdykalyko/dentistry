# frozen_string_literal: true

module Appointments
  module Services
    # A doctor no longer works at a clinic: the visits still to come there are
    # closed (a new request is rejected, a confirmed one cancelled) and each
    # patient is told why. Past ones stay, for the clinic to mark as done.
    class MembershipClosure
      def self.upcoming(membership)
        Appointment.where(dentist_profile_id: membership.dentist_profile_id, clinic_id: membership.clinic_id,
                          status: %i[pending confirmed], requested_at: Time.current..)
      end

      def self.call(membership)
        release_time(membership)
        upcoming(membership).find_each do |appointment|
          # Locked like StatusChange: the patient may be calling it off right now.
          appointment.with_lock do
            next unless appointment.pending? || appointment.confirmed?

            appointment.closed_by_departure = true
            appointment.update!(status: appointment.pending? ? :rejected : :cancelled, responded_at: Time.current)
          end
        end
      end

      # What this clinic put in the doctor's calendar no longer holds them.
      def self.release_time(membership)
        place = { dentist_profile_id: membership.dentist_profile_id, clinic_id: membership.clinic_id }
        BusyTime.where(place).where(ends_at: Time.current..).destroy_all
        DayOff.where(place).upcoming.destroy_all
      end
    end
  end
end
