# frozen_string_literal: true

# A stretch of dates when a dentist sees nobody: at any clinic when they set it
# themselves, at one clinic when that clinic closed the day for them. SlotFinder and
# SlotBoard offer no times on these dates, which also makes the appointment's
# own time validation refuse them.
class DayOff < ApplicationRecord
  self.table_name = 'days_off'

  # Further than anyone books ahead, and enough for a long holiday.
  MAX_LENGTH = 90

  belongs_to :dentist_profile
  belongs_to :clinic, optional: true

  validates :starts_on, :ends_on, presence: true
  validate :ends_on_or_after_start
  validate :not_too_long

  scope :covering, ->(dates) { where(starts_on: ..dates.max, ends_on: dates.min..) }
  scope :own, -> { where(clinic_id: nil) }
  # What closes the day at this clinic.
  scope :at_clinic, ->(clinic_id) { where(clinic_id: [nil, clinic_id]) }
  scope :upcoming, -> { where(ends_on: Date.current..).order(:starts_on) }

  def closes?(clinic_id, date)
    dates.cover?(date) && self.clinic_id.in?([nil, clinic_id])
  end

  def dates
    starts_on..ends_on
  end

  after_commit do
    Turbo::StreamsChannel.broadcast_refresh_to(dentist_profile, :requests, request_id: Turbo.current_request_id)
  end

  private

  def ends_on_or_after_start
    errors.add(:ends_on, :invalid) if starts_on && ends_on && ends_on < starts_on
  end

  def not_too_long
    errors.add(:ends_on, :invalid) if starts_on && ends_on && (ends_on - starts_on) >= MAX_LENGTH
  end
end
