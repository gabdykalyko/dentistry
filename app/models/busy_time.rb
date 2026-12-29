# frozen_string_literal: true

# A stretch when a doctor sees nobody without having a visit: «Занято» (a phone
# booking, a meeting) or a one-off break. It carries no name and no note, so it
# is safe before patients' data may be stored. SlotFinder and SlotBoard offer no
# times in it.
class BusyTime < ApplicationRecord
  include DentistTime

  MAX_LENGTH = 24.hours

  belongs_to :dentist_profile
  # Whose calendar it was made in; nil: the doctor's own.
  belongs_to :clinic, optional: true

  enum :kind, { busy: 'busy', break: 'break' }, suffix: :kind, validate: true

  validates :starts_at, :ends_at, presence: true
  validate :sound_length

  scope :overlapping, ->(from, to) { where(starts_at: ...to).where('busy_times.ends_at > ?', from) }

  after_commit :refresh_calendars

  # Who may take it off: the clinic that put it, and for a doctor's own one the
  # only clinic they work in.
  def managed_by?(clinic)
    return clinic_id == clinic.id if clinic_id

    dentist_profile.clinic_memberships.active.pluck(:clinic_id) == [clinic.id]
  end

  private

  def time_attribute = :starts_at

  def takes_dentist_time?
    new_record? || starts_at_changed? || ends_at_changed? || dentist_profile_id_changed?
  end

  def dentist_time_taken?
    Appointment.taking_time.where(dentist_profile_id:).overlapping(starts_at, ends_at).exists? ||
      self.class.where(dentist_profile_id:).where.not(id:).overlapping(starts_at, ends_at).exists?
  end

  def sound_length
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, :invalid) unless ends_at > starts_at && ends_at - starts_at <= MAX_LENGTH
  end

  # Carries no data, like Appointment#refresh_open_pages: the doctor's stream
  # is what their own day and their clinics' calendars listen to.
  def refresh_calendars
    Turbo::StreamsChannel.broadcast_refresh_to(dentist_profile, :requests, request_id: Turbo.current_request_id)
  end
end
