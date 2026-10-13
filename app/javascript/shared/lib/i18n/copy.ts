// The islands render inside a page the server has already translated, so the
// language is settled by the time they mount: <html lang> is the single source
// of truth, and no island has to be told which language it is in.
export const pickCopy = <T,>(copy: { ru: T; kk: T }): T => {
  if (typeof document === 'undefined') return copy.ru

  return document.documentElement.lang === 'kk' ? copy.kk : copy.ru
}

export const currentLocale = (): 'ru' | 'kk' =>
  typeof document !== 'undefined' && document.documentElement.lang === 'kk' ? 'kk' : 'ru'

// Where one-time codes arrive. The server says so in a meta tag, so the copy
// follows the deployment: Telegram now, SMS once a provider is wired.
export type CodeChannel = 'sms' | 'telegram'

export const codeChannel = (): CodeChannel =>
  typeof document !== 'undefined' &&
  document.querySelector('meta[name="code-channel"]')?.getAttribute('content') === 'telegram'
    ? 'telegram'
    : 'sms'

// The channel's name as the copy uses it: "Код из SMS", "Telegram коды".
export const channelName = (): string => (codeChannel() === 'telegram' ? 'Telegram' : 'SMS')

// "по SMS" / "в Telegram", and the Kazakh equivalents, for a sentence that
// says how the code travels rather than naming it.
export const channelVia = (locale: 'ru' | 'kk'): string => {
  const telegram = codeChannel() === 'telegram'
  if (locale === 'kk') return telegram ? 'Telegram-ға' : 'SMS арқылы'

  return telegram ? 'в Telegram' : 'по SMS'
}

// What Intl wants: a BCP 47 tag, not the two letters the page is tagged with.
export const intlLocale = (): string => (currentLocale() === 'kk' ? 'kk-KZ' : 'ru-RU')
