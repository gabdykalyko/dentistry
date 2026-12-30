import { getLocales } from 'expo-localization'

import type { Locale } from '@/lib/copy'

// The phone's language: Kazakh, and Russian for everything else.
export const deviceLocale = (): Locale => {
  return getLocales()[0]?.languageCode === 'kk' ? 'kk' : 'ru'
}
