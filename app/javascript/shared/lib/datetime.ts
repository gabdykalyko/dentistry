// Every time on the site is the clinic's time. A phone set to Moscow or New
// York must read the same "09:00" the card and the clinic mean, so nothing here
// formats or builds a date in the device's own zone.
// (No imports: spec/javascript/datetime_spec.rb runs this file with plain Node.)
export const TIME_ZONE = 'Asia/Almaty'
// Kazakhstan has had no daylight saving, and one offset, since March 2024.
const OFFSET = '+05:00'

// Browsers ship without Kazakh: Chromium writes «M12 29, Tue». So Kazakh is
// written out here, from numbers Intl does know.
const KK_MONTHS = ['қаңтар', 'ақпан', 'наурыз', 'сәуір', 'мамыр', 'маусым', 'шілде', 'тамыз', 'қыркүйек', 'қазан', 'қараша', 'желтоқсан']
const KK_MONTHS_SHORT = ['қаң.', 'ақп.', 'нау.', 'сәу.', 'мам.', 'мау.', 'шіл.', 'там.', 'қыр.', 'қаз.', 'қар.', 'жел.']
const KK_WEEKDAYS = ['жс', 'дс', 'сс', 'ср', 'бс', 'жм', 'сб']

const kazakh = (value: Date, options: Intl.DateTimeFormatOptions): string => {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: TIME_ZONE, hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit',
  }).formatToParts(value)
  const part = (type: string) => parts.find((item) => item.type === type)?.value ?? ''
  const [year, month, day] = [Number(part('year')), Number(part('month')), Number(part('day'))]

  const date = options.day
    ? `${day} ${(options.month === 'long' ? KK_MONTHS : KK_MONTHS_SHORT)[month - 1]}`
    : ''
  const weekday = options.weekday ? KK_WEEKDAYS[new Date(Date.UTC(year, month - 1, day)).getUTCDay()] : ''
  const time = options.hour ? `${part('hour')}:${part('minute')}` : ''

  return [weekday, date, time].filter(Boolean).join(', ')
}

export const formatInAlmaty = (value: string | Date, locale: string, options: Intl.DateTimeFormatOptions): string =>
  locale.startsWith('kk')
    ? kazakh(new Date(value), options)
    : new Intl.DateTimeFormat(locale, { ...options, timeZone: TIME_ZONE }).format(new Date(value))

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
