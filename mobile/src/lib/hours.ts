import type { Copy } from '@/lib/copy'

type Row = { weekday: number; opensAt: string; closesAt: string }

// Monday first, as Almaty reads a week.
const WEEK = [1, 2, 3, 4, 5, 6, 0]

// A week of opening hours the way a sign on the door says it: "пн–пт
// 09:00–18:00 · сб–вс закрыто", "ежедневно 09:00–21:00". The site words it the
// same way (WeekHoursHelper#week_hours with closed: true).
export function weekHours(rows: Row[], text: Copy['clinicPage']): [string, string][] {
  const byDay = WEEK.map((weekday) => {
    const ranges = rows
      .filter((row) => row.weekday === weekday)
      .map((row) => `${row.opensAt}–${row.closesAt}`)
    if (!ranges.length) return [weekday, null] as const
    return [weekday, ranges.join(', ') === '00:00–23:59' ? text.roundTheClock : ranges.join(', ')] as const
  })
  const hours = new Set(byDay.map(([, value]) => value))
  if (hours.size === 1 && byDay[0][1]) return [[text.everyDay, byDay[0][1]]]

  const runs: { days: number[]; hours: string | null }[] = []
  for (const [weekday, value] of byDay) {
    const last = runs[runs.length - 1]
    if (last && last.hours === value) last.days.push(weekday)
    else runs.push({ days: [weekday], hours: value })
  }
  return runs.map(({ days, hours: value }) => {
    const first = text.weekdays[days[0]]
    const label = days.length === 1 ? first : `${first}–${text.weekdays[days[days.length - 1]]}`
    return [label, value ?? text.closed]
  })
}
