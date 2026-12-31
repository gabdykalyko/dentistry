import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'

const json = (path) => JSON.parse(readFileSync(new URL(`../${path}`, import.meta.url), 'utf8'))

// expo-dev-launcher writes this one in English unless the app has its own.
test('asks for the local network in Russian and Kazakh', () => {
  assert.match(json('app.json').expo.ios.infoPlist.NSLocalNetworkUsageDescription, /[а-я]/)
  for (const locale of ['ru', 'kk']) assert.match(json(`locales/${locale}.json`).ios.NSLocalNetworkUsageDescription, /[а-я]/)
})
