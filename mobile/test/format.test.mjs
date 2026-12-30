import assert from 'node:assert/strict'
import { test } from 'node:test'

import { capitalizeFirst, formatDay, formatRating } from '../src/lib/format.ts'

test('a rating has a decimal comma', () => {
  assert.equal(formatRating(4), '4,0')
  assert.equal(formatRating(4.86), '4,9')
})

test('a day is capitalised at its start only, never the month', () => {
  assert.equal(capitalizeFirst(formatDay('2026-12-15', 'ru', { weekday: true, month: 'short' })), 'Вт, 15 дек.')
})
