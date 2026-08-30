# frozen_string_literal: true

# Two people could book the same half hour.
#
# Availability was checked with a SELECT and then acted on with an INSERT, which
# is a race with a window as wide as the request: two bookings arriving together
# both saw the slot free and both took it. Nobody noticed because it needs two
# patients on the same dentist in the same second — and it will happen on the
# first day the marketplace is busy, to the two people least able to shrug it
# off.
#
# The check stays where it is for a friendly error; this is the guarantee. Only
# live appointments are covered: a cancelled or rejected one has released its
# time and must not block the next patient, which is what makes the index
# partial.
class AddUniqueActiveSlotIndex < ActiveRecord::Migration[8.1]
  def change
    add_index :appointments, %i[dentist_profile_id clinic_id requested_at],
              unique: true,
              where: "status IN ('pending', 'confirmed')",
              name: 'index_appointments_on_active_slot'
  end
end
