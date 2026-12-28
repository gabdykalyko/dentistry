// Every time on the site is the clinic's time. A phone set to Moscow or New
// York must read the same "09:00" the card and the clinic mean, so nothing here
// formats or builds a date in the device's own zone.
// (No imports: spec/javascript/datetime_spec.rb runs this file with plain Node.)
export const TIME_ZONE = 'Asia/Almaty'
// Kazakhstan has had no daylight saving, and one offset, since March 2024.
const OFFSET = '+05:00'

export const formatInAlmaty = (value: string | Date, locale: string, options: Intl.DateTimeFormatOptions): string =>
  new Intl.DateTimeFormat(locale, { ...options, timeZone: TIME_ZONE }).format(new Date(value))

export const formatTime = (value: string | Date, locale: string): string =>
  formatInAlmaty(value, locale, { hour: '2-digit', minute: '2-digit' })

// A calendar day ('2026-12-28'), which is not an instant: read at noon.
export const formatDay = (day: string, locale: string): string =>
  formatInAlmaty(`${day}T12:00:00${OFFSET}`, locale, { weekday: 'short', day: 'numeric', month: 'short' })

// The day in Almaty `ahead` days from now, as '2026-12-28'.
export const almatyDay = (ahead = 0, now: Date = new Date()): string =>
  new Intl.DateTimeFormat('en-CA', { timeZone: TIME_ZONE, year: 'numeric', month: '2-digit', day: '2-digit' }).format(
    new Date(now.getTime() + ahead * 86_400_000),
  )

// '2026-12-28T10:00' as typed on the clinic's clock, with its offset.
export const almatyIso = (local: string): string => `${local}:00${OFFSET}`
