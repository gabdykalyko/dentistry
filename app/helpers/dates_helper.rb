# frozen_string_literal: true

module DatesHelper
  # These used to be strftime, because the app carried no Russian locale and
  # Rails' own `l` rendered "August 29, 2026". Now the formats live in
  # config/locales, so a Kazakh page gets Kazakh month names for free.
  def date_local(time)
    return nil if time.blank?

    l(time.to_date, format: :default)
  end

  def datetime_local(time)
    return nil if time.blank?

    l(time.in_time_zone, format: :long)
  end

  # The column heading over a day's free times. "Today" and "tomorrow" are what
  # somebody scanning for the soonest appointment is actually reading for; after
  # that a weekday and a date say more than a bare date does. Two short lines,
  # "сегодня" or "пт" over "16 окт.", so a narrow column never cuts them.
  def slot_day_heading(date)
    first = if date == Date.current then t('dates.today')
            elsif date == Date.current + 1 then t('dates.tomorrow')
            else l(date, format: :weekday)
            end
    [first, l(date, format: :short_day)]
  end

  # The one line over a card's nearest times: "Сегодня, 14 дек." or
  # "Ср, 16 дек.".
  def slot_day_label(date)
    first, second = slot_day_heading(date)
    "#{first.upcase_first}, #{second}"
  end
end
