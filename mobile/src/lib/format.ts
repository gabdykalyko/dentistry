import type { Locale } from '@/lib/copy'

// Requests carry an instant; the clinic means Almaty time, wherever the phone is.
export const formatWhen = (iso: string, locale: Locale) =>
  new Intl.DateTimeFormat(locale === 'kk' ? 'kk-KZ' : 'ru-RU', {
    timeZone: 'Asia/Almaty',
    weekday: 'short',
    day: 'numeric',
    month: 'long',
    hour: '2-digit',
    minute: '2-digit',
  }).format(new Date(iso))
