import React from 'react'
import { intlLocale, localePath, pickCopy } from '@shared/lib/i18n/copy'
import { formatInAlmaty } from '@shared/lib/datetime'

interface BookingDoneProps {
  dentistName: string
  clinicName: string
  at: string
  whatsappUrl?: string
  // The profile's form offers another request; the dialog offers to close.
  onAgain?: () => void
  againLabel?: string
}

const COPY = pickCopy({
  ru: {
    title: 'Заявка отправлена',
    lead: 'Клиника получила вашу заявку. Время станет точным, когда она его подтвердит.',
    dentist: 'Врач',
    clinic: 'Клиника',
    when: 'Когда',
    next: 'Что дальше',
    steps: [
      ['Заявка отправлена', 'Только что'],
      ['Клиника подтвердит время', 'Ответ придёт в Telegram и появится в «Моих записях»'],
      ['Приём', 'Накануне напомним о визите'],
    ],
    myVisits: 'Мои записи',
    whatsapp: 'Написать в WhatsApp',
  },
  kk: {
    title: 'Өтінім жіберілді',
    lead: 'Клиника өтініміңізді алды. Уақытты клиника растаған соң нақты болады.',
    dentist: 'Дәрігер',
    clinic: 'Клиника',
    when: 'Қашан',
    next: 'Әрі қарай не болады',
    steps: [
      ['Өтінім жіберілді', 'Дәл қазір'],
      ['Клиника уақытты растайды', 'Жауап Telegram-ға келеді және «Менің жазбаларымда» көрінеді'],
      ['Қабылдау', 'Бір күн бұрын еске саламыз'],
    ],
    myVisits: 'Менің жазбаларым',
    whatsapp: 'WhatsApp-қа жазу',
  },
})

const CheckIcon: React.FC<{ className?: string }> = ({ className }) => (
  <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth={2}
       strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    <path d="M5 12.5l4.5 4.5L19 7.5" />
  </svg>
)

export const WhatsappIcon: React.FC<{ className?: string }> = ({ className }) => (
  <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth={1.7}
       strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    <path d="M4 20l1.2-3.8A8.5 8.5 0 1 1 7.9 19z" />
    <path d="M9 8.3c0 3.3 3.4 6.7 6.7 6.7l1-1.7-2-1-1 .8c-1-.5-1.9-1.4-2.4-2.4l.8-1-1-2z" />
  </svg>
)

// The secondary way to a clinic: a plain link, counted by the page's
// data-track listener (shared/lib/track).
export const WhatsappLink: React.FC<{ url: string; label?: string; className?: string }> = ({ url, label, className }) => (
  <a
    href={url}
    target="_blank"
    rel="noopener"
    data-track="whatsapp_opened"
    className={
      className ??
      'inline-flex items-center justify-center gap-2 rounded-full border border-line bg-surface px-5 py-2.5 text-sm font-semibold text-pine-strong transition hover:border-pine hover:bg-pine-tint'
    }
  >
    <WhatsappIcon className="h-5 w-5" />
    {label ?? COPY.whatsapp}
  </a>
)

// After a request: what was sent, and what happens next. The same screen in
// the profile's form and in the dialog a slot opens, so a patient learns one
// shape: sent → the clinic confirms → the visit.
export const BookingDone: React.FC<BookingDoneProps> = ({ dentistName, clinicName, at, whatsappUrl, onAgain, againLabel }) => {
  const when = formatInAlmaty(at, intlLocale(), {
    weekday: 'short',
    day: 'numeric',
    month: 'long',
    hour: '2-digit',
    minute: '2-digit',
  })

  return (
    <div className="space-y-5" role="status">
      <div className="flex items-start gap-3">
        <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-pine text-white">
          <CheckIcon className="h-6 w-6" />
        </span>
        <div>
          <p className="font-display text-2xl text-ink">{COPY.title}</p>
          <p className="mt-1 text-sm leading-6 text-ink-soft">{COPY.lead}</p>
        </div>
      </div>

      <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-2 rounded-2xl border border-line bg-surface p-4 text-sm">
        <dt className="text-ink-faint">{COPY.dentist}</dt>
        <dd className="font-medium text-ink">{dentistName}</dd>
        <dt className="text-ink-faint">{COPY.clinic}</dt>
        <dd className="font-medium text-ink">{clinicName}</dd>
        <dt className="text-ink-faint">{COPY.when}</dt>
        <dd className="font-medium text-ink">{when}</dd>
      </dl>

      <div>
        <p className="text-xs font-semibold uppercase tracking-wider text-ink-faint">{COPY.next}</p>
        <ol className="mt-3">
          {COPY.steps.map(([title, note], index) => {
            const done = index === 0
            const last = index === COPY.steps.length - 1
            return (
              <li key={title} className="relative flex gap-3 pb-4 last:pb-0">
                {!last ? (
                  <span aria-hidden="true" className={`absolute left-[11px] top-6 h-[calc(100%-1.25rem)] w-0.5 ${done ? 'bg-pine' : 'bg-line'}`} />
                ) : null}
                <span
                  className={`relative flex h-6 w-6 shrink-0 items-center justify-center rounded-full border-2 ${
                    done ? 'border-pine bg-pine text-white' : 'border-line-strong bg-surface'
                  }`}
                >
                  {done ? <CheckIcon className="h-3.5 w-3.5" /> : null}
                </span>
                <div className="-mt-0.5">
                  <p className={`text-sm font-semibold ${done ? 'text-ink' : 'text-ink-soft'}`}>{title}</p>
                  <p className="text-xs leading-5 text-ink-faint">{note}</p>
                </div>
              </li>
            )
          })}
        </ol>
      </div>

      <div className="flex flex-wrap gap-2">
        <a
          href={localePath('/visits')}
          className="inline-flex items-center justify-center rounded-full bg-pine px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-pine-strong"
        >
          {COPY.myVisits}
        </a>
        {whatsappUrl ? <WhatsappLink url={whatsappUrl} /> : null}
        {onAgain && againLabel ? (
          <button
            type="button"
            onClick={onAgain}
            className="rounded-full px-3 py-2.5 text-sm font-medium text-ink-soft transition hover:text-pine"
          >
            {againLabel}
          </button>
        ) : null}
      </div>
    </div>
  )
}
