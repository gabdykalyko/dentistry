# frozen_string_literal: true

# A week of hours the way a sign on the door says it: "пн–пт 09:00–17:00 ·
# сб 10:00–14:00", "ежедневно 09:00–21:00", "круглосуточно". Seven identical
# rows say nothing a reader has to work out themselves.
module WeekHoursHelper
  WEEK = [1, 2, 3, 4, 5, 6, 0].freeze # Monday first, as Almaty reads a week

  # rows_by_weekday: { wday => [record responding to to_range_s] } — a clinic's
  # opening hours or a dentist's schedule. Returns [[days_label, hours], ...].
  # `closed:` names the days with no hours ("сб–вс закрыто"), for a clinic's
  # door; a dentist's line leaves them out.
  def week_hours(rows_by_weekday, closed: false)
    texts = WEEK.map { |wday| [wday, hours_text(rows_by_weekday[wday])] }
    return [[t('week_hours.every_day'), texts.first.last]] if texts.map(&:last).uniq.size == 1 && texts.first.last

    texts.chunk_while { |(_, a), (_, b)| a == b }.filter_map do |run|
      text = run.first.last || (t('opening.closed_short') if closed)
      [days_label(run.map(&:first)), text] if text
    end
  end

  def week_hours_line(rows_by_weekday)
    week_hours(rows_by_weekday).map { |days, hours| "#{days} #{hours}" }.join(' · ')
  end

  private

  def hours_text(rows)
    return nil if rows.blank?

    ranges = rows.map(&:to_range_s)
    ranges == ['00:00–23:59'] ? t('opening.round_the_clock').downcase : ranges.join(', ')
  end

  def days_label(wdays)
    names = t('date.abbr_day_names').map(&:downcase)
    wdays.one? ? names[wdays.first] : "#{names[wdays.first]}–#{names[wdays.last]}"
  end
end
