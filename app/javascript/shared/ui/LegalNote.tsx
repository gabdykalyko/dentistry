import { currentLocale, pickCopy } from '@shared/lib/i18n/copy'

// Under every button that books or registers: pressing it accepts the terms
// and gives consent to processing (views/legal, Legal::VERSION). The server
// records that acceptance when the booking or the account is created, so the
// note has to sit wherever those buttons do.
const COPY = pickCopy({
  ru: { before: 'Продолжая, вы принимаете ', terms: 'пользовательское соглашение', and: ' и даёте ', consent: 'согласие на обработку персональных данных', after: '.' },
  kk: { before: 'Жалғастыра отырып, сіз ', terms: 'пайдаланушы келісімін', and: ' қабылдайсыз және ', consent: 'дербес деректерді өңдеуге келісім', after: ' бересіз.' },
})

export function LegalNote() {
  const prefix = currentLocale() === 'kk' ? '/kk' : ''
  const link = 'underline decoration-line underline-offset-2 transition hover:text-pine'

  return (
    <p className="text-xs leading-5 text-ink-faint">
      {COPY.before}
      <a href={`${prefix}/terms`} target="_blank" rel="noopener" className={link}>
        {COPY.terms}
      </a>
      {COPY.and}
      <a href={`${prefix}/consent`} target="_blank" rel="noopener" className={link}>
        {COPY.consent}
      </a>
      {COPY.after}
    </p>
  )
}
