# frozen_string_literal: true

# One stretch of a weekday when a clinic is open. Several rows per weekday cover
# a lunch break without a special case.
class OpeningHour < ApplicationRecord
  belongs_to :clinic

  validates :weekday, presence: true, inclusion: { in: 0..6 }
  validates :opens_at, :closes_at, presence: true
  validate :closes_after_opens

  scope :in_order, -> { order(:weekday, :opens_at) }
  scope :for_weekday, ->(weekday) { where(weekday:) }
  # A clinic that is open right now. Wall-clock comparison, which is what these
  # columns hold — see config.active_record.time_zone_aware_types.
  scope :covering, lambda { |time|
    for_weekday(time.wday).where(opens_at: ..time.strftime('%H:%M:%S'))
                          .where(closes_at: time.strftime('%H:%M:%S')..)
  }

  def weekday_name
    I18n.t('date.abbr_day_names')[weekday].downcase
  end

  def to_range_s
    "#{opens_at.strftime('%H:%M')}–#{closes_at.strftime('%H:%M')}"
  end

  def covers?(time)
    clock = time.strftime('%H:%M:%S')

    clock.between?(opens_at.strftime('%H:%M:%S'), closes_at.strftime('%H:%M:%S'))
  end

  # The whole of it, on this weekday.
  def covers_visit?(from, to)
    from.wday == weekday && covers?(from) && covers?(to - 1.minute)
  end

  def round_the_clock?
    opens_at.strftime('%H:%M') == '00:00' && closes_at.strftime('%H:%M') == '23:59'
  end

  private

  def closes_after_opens
    return if opens_at.blank? || closes_at.blank?
    return if closes_at > opens_at

    errors.add(:closes_at, :invalid)
  end
end
