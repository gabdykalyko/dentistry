import type { Locale } from '@/lib/copy'

// Dates, times and money for the screens, in plain JavaScript.
//
// Not Intl: Hermes ships only part of it, and which part depends on the
// platform and the build — PluralRules is missing outright, and DateTimeFormat
// ignores `timeZone` on some devices. A screen that renders on the simulator
// and crashes on a phone with "undefined cannot be used as a constructor" is
// what that looks like. Two languages and one time zone are small enough to
// write out.

// Kazakhstan is UTC+5 all year (one zone since 2024, no daylight saving), and
// every time in this product is the clinic's wall clock in Almaty.
const ALMATY_OFFSET_MS = 5 * 60 * 60 * 1000

const WEEKDAYS_SHORT: Record<Locale, string[]> = {
  ru: ['вс', 'пн', 'вт', 'ср', 'чт', 'пт', 'сб'],
  kk: ['жс', 'дс', 'сс', 'ср', 'бс', 'жм', 'сб'],
}

// Russian months in the genitive ("15 октября"); Kazakh keeps the nominative.
const MONTHS: Record<Locale, string[]> = {
  ru: ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'],
  kk: ['қаңтар', 'ақпан', 'наурыз', 'сәуір', 'мамыр', 'маусым', 'шілде', 'тамыз', 'қыркүйек', 'қазан', 'қараша', 'желтоқсан'],
}

const MONTHS_SHORT: Record<Locale, string[]> = {
  ru: ['янв.', 'февр.', 'мар.', 'апр.', 'мая', 'июн.', 'июл.', 'авг.', 'сент.', 'окт.', 'нояб.', 'дек.'],
  kk: ['қаң.', 'ақп.', 'нау.', 'сәу.', 'мам.', 'мау.', 'шіл.', 'там.', 'қыр.', 'қаз.', 'қар.', 'жел.'],
}

type Parts = { year: number; month: number; day: number; weekday: number; hour: number; minute: number }

// An instant ("2026-10-15T09:30:00+05:00", a Date) as Almaty sees it, or a
// calendar day ("2026-10-15") as it is.
const parts = (value: string | Date): Parts => {
  if (typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value)) {
    const [year, month, day] = value.split('-').map(Number)
    const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay()
    return { year, month: month - 1, day, weekday, hour: 0, minute: 0 }
  }
  const shifted = new Date(new Date(value).getTime() + ALMATY_OFFSET_MS)
  return {
    year: shifted.getUTCFullYear(),
    month: shifted.getUTCMonth(),
    day: shifted.getUTCDate(),
    weekday: shifted.getUTCDay(),
    hour: shifted.getUTCHours(),
    minute: shifted.getUTCMinutes(),
  }
}

const pad = (n: number) => String(n).padStart(2, '0')

// "09:30"
export const formatTime = (value: string | Date) => {
  const { hour, minute } = parts(value)
  return `${pad(hour)}:${pad(minute)}`
}

// "пт, 15" · "пт, 15 окт." · "15 октября" · "пт, 15 октября"
export const formatDay = (
  value: string | Date,
  locale: Locale,
  { weekday = false, month }: { weekday?: boolean; month?: 'short' | 'long' } = {},
) => {
  const p = parts(value)
  const monthName = month === 'long' ? MONTHS[locale][p.month] : month === 'short' ? MONTHS_SHORT[locale][p.month] : null
  const date = monthName ? `${p.day} ${monthName}` : String(p.day)
  return weekday ? `${WEEKDAYS_SHORT[locale][p.weekday]}, ${date}` : date
}

// "15.10.2026"
export const formatNumericDate = (value: string | Date) => {
  const p = parts(value)
  return `${pad(p.day)}.${pad(p.month + 1)}.${p.year}`
}

// Requests carry an instant; the clinic means Almaty time, wherever the phone
// is. "пт, 15 октября, 09:30"
export const formatWhen = (iso: string, locale: Locale) =>
  `${formatDay(iso, locale, { weekday: true, month: 'long' })}, ${formatTime(iso)}`

// "4,0": both languages write a decimal comma.
export const formatRating = (value: number) => value.toFixed(1).replace('.', ',')

// "Пт, 15 дек.": the first letter only; CSS "capitalize" would give «Дек.».
export const capitalizeFirst = (text: string) => text.charAt(0).toUpperCase() + text.slice(1)

// "150 000 ₸", grouped with a no-break space so it never wraps mid-number.
export const formatMoney = (amount: number) =>
  `${String(Math.round(amount)).replace(/\B(?=(\d{3})+(?!\d))/g, ' ')} ₸`

// A clinic's price for a service, as the site words it (PricesHelper#price_range):
// "15 000 ₸", "15 000 ₸ — 20 000 ₸", "до 20 000 ₸", or «Цена по запросу».
export const priceLine = (from: number | null | undefined, to: number | null | undefined, text: { priceOnRequest: string; upTo: string }) => {
  if (from == null && to == null) return text.priceOnRequest
  if (from != null && to != null && to !== from) return `${formatMoney(from)} — ${formatMoney(to)}`
  if (from != null) return formatMoney(from)
  return `${text.upTo} ${formatMoney(to ?? 0)}`
}
