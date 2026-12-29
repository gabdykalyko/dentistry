# frozen_string_literal: true

# From when to when a visit takes its doctor, and holding that time
# (DentistTime). The length is the clinic's (VisitLength), half an hour when it
# said nothing.
module VisitTime
  extend ActiveSupport::Concern

  # The step patients book by, and the usual length.
  DEFAULT_MINUTES = 30
  MAX_MINUTES = 480
  # A completed visit still takes time: it may be marked done before its end.
  TAKING_TIME = %w[pending confirmed completed].freeze

  included do
    include DentistTime

    validates :duration_minutes, numericality: { only_integer: true, in: DEFAULT_MINUTES..MAX_MINUTES }
    validate { errors.add(:duration_minutes, :invalid) unless (duration_minutes.to_i % DEFAULT_MINUTES).zero? }

    scope :taking_time, -> { where(status: TAKING_TIME) }
    scope :overlapping, lambda { |from, to|
      where("appointments.requested_at < ? AND appointments.requested_at + appointments.duration_minutes * interval '1 minute' > ?",
            to, from)
    }
  end

  def ends_at
    requested_at + duration_minutes.minutes
  end

  def visit_time_passed?
    (scheduled_at || requested_at) <= Time.current
  end

  private

  def time_attribute = :requested_at

  def takes_dentist_time?
    return false unless pending? || confirmed?

    new_record? || requested_at_changed? || duration_minutes_changed? || dentist_profile_id_changed? ||
      TAKING_TIME.exclude?(status_in_database)
  end

  # Live visits are the exclusion constraint's to refuse; it does not cover the
  # completed ones.
  def dentist_time_taken?
    return true if closed_day?

    BusyTime.where(dentist_profile_id:).overlapping(requested_at, ends_at).exists? ||
      self.class.completed.where(dentist_profile_id:).where.not(id:).overlapping(requested_at, ends_at).exists?
  end

  # Closed while this visit was being made (Dentists::Services::DaysOff holds
  # the same lock). A visit already on a closed day may still change its length.
  def closed_day?
    return false unless new_record? || requested_at_changed?

    DayOff.where(dentist_profile_id:).at_clinic(clinic_id).covering([requested_at.to_date]).exists?
  end
end
