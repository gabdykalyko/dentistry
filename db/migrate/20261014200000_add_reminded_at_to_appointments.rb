# frozen_string_literal: true

# When the patient was reminded of the visit the day before, so the reminder
# goes once however often AppointmentReminderJob runs.
class AddRemindedAtToAppointments < ActiveRecord::Migration[8.1]
  def change
    add_column :appointments, :reminded_at, :datetime
  end
end
