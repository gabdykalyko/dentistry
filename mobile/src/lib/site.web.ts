import type { Locale } from '@/lib/copy'

// On the web the site is the same origin and the same session: its page opens
// in this tab, as a link would.
export function openSitePage(path: string, locale: Locale) {
  window.location.assign(`${locale === 'kk' ? '/kk' : ''}${path}`)
}
