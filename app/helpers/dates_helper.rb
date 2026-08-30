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
  # that a weekday and a date say more than a bare date does.
  def slot_day_label(date)
    return t('dates.today') if date == Date.current
    return t('dates.tomorrow') if date == Date.current + 1

    l(date, format: :day_month)
  end
end
