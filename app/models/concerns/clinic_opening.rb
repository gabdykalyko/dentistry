# frozen_string_literal: true

# Whether a clinic is open now, and when it opens next.
module ClinicOpening
  extend ActiveSupport::Concern

  # What to put on a card: open until when, or when it opens next. Nil when the
  # clinic has not filled its hours in, and the card then says nothing rather
  # than guessing.
  def opening_status(now = Time.current)
    return nil if opening_hours.empty?

    current = current_opening(now)
    current ? open_status(current) : closed_status(now)
  end

  private

  def current_opening(now)
    opening_hours.to_a.select { |hour| hour.weekday == now.wday }.find { |hour| hour.covers?(now) }
  end

  def open_status(opening)
    return { open: true, round_the_clock: true } if opening.round_the_clock?

    { open: true, until: opening.closes_at.strftime('%H:%M') }
  end

  def closed_status(now)
    upcoming, days_ahead = next_opening(now)

    { open: false, today: days_ahead&.zero?, next_day: upcoming&.weekday_name,
      next_time: upcoming&.opens_at&.strftime('%H:%M') }
  end

  # The soonest stretch that starts after now, looking through the week.
  def next_opening(now)
    ordered = opening_hours.in_order.to_a

    (0..7).each do |offset|
      weekday = (now.wday + offset) % 7
      candidates = ordered.select { |hour| hour.weekday == weekday }
      candidates = candidates.reject { |hour| hour.opens_at.strftime('%H:%M') <= now.strftime('%H:%M') } if offset.zero?
      found = candidates.min_by(&:opens_at)
      return [found, offset] if found
    end

    nil
  end
end
