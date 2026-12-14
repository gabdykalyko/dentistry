// The islands render inside a page the server has already translated, so the
// language is settled by the time they mount: <html lang> is the single source
// of truth, and no island has to be told which language it is in.
export const pickCopy = <T,>(copy: { ru: T; kk: T }): T => {
  if (typeof document === 'undefined') return copy.ru

  return document.documentElement.lang === 'kk' ? copy.kk : copy.ru
}

export const currentLocale = (): 'ru' | 'kk' =>
  typeof document !== 'undefined' && document.documentElement.lang === 'kk' ? 'kk' : 'ru'

// What Intl wants: a BCP 47 tag, not the two letters the page is tagged with.
export const intlLocale = (): string => (currentLocale() === 'kk' ? 'kk-KZ' : 'ru-RU')

// A site path in the page's language: Kazakh pages live under /kk.
export const localePath = (path: string): string => (currentLocale() === 'kk' ? `/kk${path}` : path)
