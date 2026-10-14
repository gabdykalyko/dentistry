# frozen_string_literal: true

# The day before a confirmed visit, the patient is reminded: by SMS, and by
# push if they use the app. A visit booked weeks ahead is the one people forget,
# and a missed visit costs the clinic the hour and the patient the next free
# one — the two-month horizon (SlotFinder) is only safe with this behind it.
#
# Runs every fifteen minutes (config/recurring.yml) and takes each visit whose
# time is within the next day. A visit booked less than a day ahead is skipped:
# the confirmation that just arrived is reminder enough.
class AppointmentReminderJob < ApplicationJob
  queue_as :default

  AHEAD = 24.hours

  def perform
    due.find_each do |appointment|
      # Claimed with a conditional update, so two runs at once remind once.
      # rubocop:disable-next Rails/SkipsModelValidations -- a claim, not an edit
      claimed = Appointment.where(id: appointment.id, reminded_at: nil).update_all(reminded_at: Time.current)
      Appointments::Services::Notifier.new(appointment).remind_patient if claimed == 1
    end
  end

  private

  def due
    now = Time.current
    Appointment.confirmed
               .where(reminded_at: nil)
               .where(requested_at: now..(now + AHEAD))
               .where('appointments.created_at < appointments.requested_at - ?::interval', "#{AHEAD.to_i} seconds")
  end
end
