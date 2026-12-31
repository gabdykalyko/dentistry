import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { test } from 'node:test'
import { fileURLToPath } from 'node:url'

const src = fileURLToPath(new URL('../src', import.meta.url))

// A shared accessory id loses «Готово» on a reused native input (see DoneInput).
test('only DoneInput ties a bar to a field', () => {
  const offenders = readdirSync(src, { recursive: true })
    .filter((file) => file.endsWith('.tsx') && !file.endsWith('DoneInput.tsx'))
    .filter((file) => /inputAccessoryViewID|<InputAccessoryView/.test(readFileSync(`${src}/${file}`, 'utf8')))

  assert.deepEqual(offenders, [])
})
