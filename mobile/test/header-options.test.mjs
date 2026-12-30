import assert from 'node:assert/strict'
import { test } from 'node:test'

import { tabHeaderOptions } from '../src/lib/header-options.ts'

const colors = { canvas: 'paper', ink: 'ink' }

test('paints nothing behind a large title on iOS, where it would hide it', () => {
  const options = tabHeaderOptions('ios', 'Поиск', colors)

  assert.equal(options.headerLargeTitle, true)
  assert.equal('headerStyle' in options, false)
  assert.equal('headerLargeStyle' in options, false)
})

test('keeps the warm header on Android, which has no large title', () => {
  const options = tabHeaderOptions('android', 'Поиск', colors)

  assert.equal(options.headerLargeTitle, false)
  assert.deepEqual(options.headerStyle, { backgroundColor: 'paper' })
})
