// Counted words in both languages, at the numbers where Russian changes form.
// Run: npm test (Node strips the types itself).
import assert from 'node:assert/strict'
import { test } from 'node:test'

import { copyFor } from '../src/lib/copy.ts'

const COUNTS = [1, 2, 5, 21, 90]

const EXPECTED = {
  ru: {
    'search.experience': ['стаж 1 год', 'стаж 2 года', 'стаж 5 лет', 'стаж 21 год', 'стаж 90 лет'],
    'search.reviews': ['1 отзыв', '2 отзыва', '5 отзывов', '21 отзыв', '90 отзывов'],
    'search.cases': ['1 работа', '2 работы', '5 работ', '21 работа', '90 работ'],
    'stars': ['1 звезда', '2 звезды', '5 звёзд', '21 звезда', '90 звёзд'],
    'dentistPage.visits': ['1 визит', '2 визита', '5 визитов', '21 визит', '90 визитов'],
  },
  kk: {
    'search.experience': COUNTS.map((n) => `өтілі ${n} жыл`),
    'search.reviews': COUNTS.map((n) => `${n} пікір`),
    'search.cases': COUNTS.map((n) => `${n} жұмыс`),
    'stars': COUNTS.map((n) => `${n} жұлдыз`),
    'dentistPage.visits': COUNTS.map((n) => `${n} рет келу`),
  },
}

for (const [locale, phrases] of Object.entries(EXPECTED)) {
  test(`counted words, ${locale}`, () => {
    for (const [path, expected] of Object.entries(phrases)) {
      const say = path.split('.').reduce((node, key) => node[key], copyFor(locale))
      assert.deepEqual(COUNTS.map((count) => say(count)), expected, path)
    }
  })
}
