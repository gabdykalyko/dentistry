import assert from 'node:assert/strict'
import { test } from 'node:test'

import { pollStep } from '../src/lib/sign-in.ts'

test('a sign-in nobody confirmed in time is expired', () => {
  assert.deepEqual(pollStep('PENDING', false), { end: null, lost: false })
  assert.equal(pollStep('EXPIRED', false).end, 'expired')
})

test('expired after a dropped request may have been confirmed: said as such', () => {
  const { lost } = pollStep(null, false)
  assert.equal(pollStep('EXPIRED', lost).end, 'lost')
})

test('a drop followed by «still waiting» lost nothing', () => {
  const { lost } = pollStep('PENDING', pollStep(null, false).lost)
  assert.equal(pollStep('EXPIRED', lost).end, 'expired')
})
