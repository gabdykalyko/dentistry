# frozen_string_literal: true

# How long a visit takes and, when known, for which procedure. Every existing
# visit keeps its half hour (the default), so the new constraint asks of them
# exactly what the old one did and cannot fail on live data. The constraint is
# replaced inside the migration's transaction: there is no moment without one.
class AddLengthToAppointments < ActiveRecord::Migration[8.1]
  LIVE = "status IN ('pending', 'confirmed') AND NOT overlap_allowed"
  NAME = 'appointments_dentist_time_free'

  def up
    add_column :appointments, :duration_minutes, :integer, null: false, default: 30
    add_column :appointments, :service_id, :uuid
    # Existing rows all have the default, so checking them is instant; building
    # the exclusion index blocks writes for as long as it takes to read a beta's
    # few hundred requests, as the migration that introduced it did.
    safety_assured do
      add_check_constraint :appointments, 'duration_minutes BETWEEN 30 AND 480 AND duration_minutes % 30 = 0',
                           name: 'appointments_duration_in_half_hours'
      add_foreign_key :appointments, :services, on_delete: :nullify
      remove_exclusion_constraint :appointments, name: NAME
      add_exclusion_constraint :appointments,
                               "dentist_profile_id WITH =, tsrange(requested_at, requested_at + duration_minutes * interval '1 minute') WITH &&",
                               using: :gist, where: LIVE, name: NAME
    end
  end

  # Visits longer than half an hour are kept apart by their first half hour
  # again: weaker, never violated by what the longer rule let in.
  def down
    safety_assured do
      remove_exclusion_constraint :appointments, name: NAME
      add_exclusion_constraint :appointments,
                               "dentist_profile_id WITH =, tsrange(requested_at, requested_at + interval '30 minutes') WITH &&",
                               using: :gist, where: LIVE, name: NAME
      remove_foreign_key :appointments, :services
      remove_check_constraint :appointments, name: 'appointments_duration_in_half_hours'
      remove_column :appointments, :service_id
      remove_column :appointments, :duration_minutes
    end
  end
end
