import { Linking } from 'react-native'

import { API_URL } from '@/api/client'
import type { Locale } from '@/lib/copy'

// A page of the site that the app does not have (a portrait, education, a
// clinic's public page), in the person's language. On a phone it opens in the
// browser; the web build has its own site.web.ts.
export function openSitePage(path: string, locale: Locale) {
  return Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}${path}`)
}
