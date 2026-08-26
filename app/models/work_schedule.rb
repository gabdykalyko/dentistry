# frozen_string_literal: true

# One stretch of a weekday when a dentist sees patients at a clinic. Several
# rows per weekday are allowed, so a split day (morning here, evening there)
# needs no special case.
class WorkSchedule < ApplicationRecord
  WEEKDAY_NAMES = %w[вс пн вт ср чт пт сб].freeze

  belongs_to :clinic_membership

  validates :weekday, presence: true, inclusion: { in: 0..6 }
  validates :starts_at, :ends_at, presence: true
  validate :ends_after_starts

  scope :for_weekday, ->(weekday) { where(weekday:) }
  scope :in_order, -> { order(:weekday, :starts_at) }

  def weekday_name
    WEEKDAY_NAMES.fetch(weekday)
  end

  def to_range_s
    "#{starts_at.strftime('%H:%M')}–#{ends_at.strftime('%H:%M')}"
  end

  private

  def ends_after_starts
    return if starts_at.blank? || ends_at.blank?
    return if ends_at > starts_at

    errors.add(:ends_at, :invalid)
  end
end
