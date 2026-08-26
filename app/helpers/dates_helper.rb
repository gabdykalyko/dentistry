# frozen_string_literal: true

module DatesHelper
  # The interface is Russian but the app carries no ru locale, so Rails' own
  # `l` renders "August 29, 2026". One helper keeps dates reading the same
  # everywhere instead of a strftime per view.
  def date_ru(time)
    return nil if time.blank?

    time.strftime('%d.%m.%Y')
  end

  def datetime_ru(time)
    return nil if time.blank?

    time.strftime('%d.%m.%Y, %H:%M')
  end
end
