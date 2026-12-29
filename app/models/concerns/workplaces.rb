# frozen_string_literal: true

# The clinics a person has something to do with today: those they run and those
# they are a doctor of. Whose patients they may see follows from it
# (Appointment#patient_known_to?).
module Workplaces
  extend ActiveSupport::Concern

  # Asked for a whole list of visits, so the clinics are read once.
  def works_at?(clinic_id)
    @workplaces ||= managed_clinics.pluck(:id) | doctor_at
    @workplaces.include?(clinic_id)
  end

  private

  def doctor_at
    dentist_profile ? dentist_profile.clinic_memberships.active.pluck(:clinic_id) : []
  end
end
