import assert from 'node:assert/strict'
import { test } from 'node:test'

import { freshness } from '../src/lib/freshness.ts'

test('books only from an answer received while the screen is open', () => {
  assert.equal(freshness({ answered: false, failed: false }), 'checking')
  assert.equal(freshness({ answered: true, failed: false }), 'fresh')
  assert.equal(freshness({ answered: true, failed: true }), 'stale')
  assert.equal(freshness({ answered: false, failed: true }), 'stale')
})
