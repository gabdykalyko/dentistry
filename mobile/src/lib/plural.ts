import type { Locale } from './copy'

// Russian counts in three forms (1 работа, 2 работы, 5 работ); Kazakh in one.
// Written out rather than Intl.PluralRules, which Hermes does not have (see
// lib/format.ts).
export const plural = (locale: Locale, count: number, forms: [string, string, string]) => {
  if (locale === 'kk') return forms[2]
  const n = Math.abs(Math.trunc(count))
  const last = n % 10
  const lastTwo = n % 100
  if (last === 1 && lastTwo !== 11) return forms[0]
  if (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14)) return forms[1]
  return forms[2]
}
