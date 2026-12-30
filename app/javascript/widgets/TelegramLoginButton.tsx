import React from 'react'
import { Button } from '@shared/ui/Button'
import { pickCopy } from '@shared/lib/i18n/copy'
import { useTelegramLogin, type TelegramLoginUser } from '@shared/lib/telegram-login'

const COPY = pickCopy({
  ru: {
    button: 'Войти через Telegram',
    waiting: 'Ждём подтверждения в Telegram…',
    hint: 'Запомните код. В Telegram нажмите «Start», затем этот код — и возвращайтесь сюда.',
    codeLabel: 'Ваш код',
    open: 'Открыть Telegram',
    cancel: 'Отмена',
    done: 'Готово, входим…',
    rejected: 'Вход отменён в Telegram.',
    expired: 'Время вышло. Попробуйте ещё раз.',
    unavailable: 'Вход через Telegram сейчас недоступен. Попробуйте позже.',
  },
  kk: {
    button: 'Telegram арқылы кіру',
    waiting: 'Telegram-да растауды күтудеміз…',
    hint: 'Кодты есте сақтаңыз. Telegram-да «Start», содан кейін осы кодты басыңыз да, осында оралыңыз.',
    codeLabel: 'Сіздің кодыңыз',
    open: 'Telegram-ды ашу',
    cancel: 'Болдырмау',
    done: 'Дайын, кіріп жатырмыз…',
    rejected: 'Кіру Telegram-да тоқтатылды.',
    expired: 'Уақыт бітті. Қайталап көріңіз.',
    unavailable: 'Telegram арқылы кіру қазір қолжетімсіз. Кейінірек көріңіз.',
  },
})

const TelegramIcon: React.FC = () => (
  <svg viewBox="0 0 24 24" aria-hidden="true" fill="currentColor">
    <path d="M21.94 4.3 18.7 19.6c-.24 1.08-.88 1.35-1.79.84l-4.94-3.64-2.38 2.3c-.26.26-.48.48-.99.48l.35-5.03 9.16-8.27c.4-.35-.09-.55-.62-.2L6.17 13.2l-4.87-1.52c-1.06-.33-1.08-1.06.22-1.57L20.55 2.8c.88-.32 1.65.2 1.39 1.5Z" />
  </svg>
)

interface Props {
  onSignedIn: (user: TelegramLoginUser) => void
  className?: string
}

// The only way in during the beta. Needs the store (it speaks GraphQL).
export const TelegramLoginButton: React.FC<Props> = ({ onSignedIn, className }) => {
  const { state, link, code, begin, cancel } = useTelegramLogin(onSignedIn)

  if (state === 'waiting' || state === 'done') {
    return (
      <div className={`space-y-2 rounded-xl border border-line bg-pine-tint p-4 text-sm text-pine-strong ${className ?? ''}`}>
        <p className="flex items-center gap-2 font-medium">
          <span className="inline-block size-2.5 animate-pulse rounded-full bg-pine" />
          {state === 'done' ? COPY.done : COPY.waiting}
        </p>
        {state === 'waiting' && (
          <>
            {code && (
              <p className="text-center">
                <span className="block text-ink-soft">{COPY.codeLabel}</span>
                <span className="block text-4xl font-bold tracking-[0.3em] text-ink tabular-nums">{code}</span>
              </p>
            )}
            <p>{COPY.hint}</p>
            {link && (
              <Button asChild className="w-full">
                <a href={link} target="_blank" rel="noopener noreferrer">
                  <TelegramIcon />
                  {COPY.open}
                </a>
              </Button>
            )}
            <button type="button" onClick={cancel} className="block min-h-10 w-full text-ink-soft hover:underline">
              {COPY.cancel}
            </button>
          </>
        )}
      </div>
    )
  }

  return (
    <div className={`space-y-2 ${className ?? ''}`}>
      <Button type="button" className="w-full" onClick={begin} disabled={state === 'unavailable'}>
        <TelegramIcon />
        {COPY.button}
      </Button>
      {state === 'rejected' && <p className="text-sm text-danger">{COPY.rejected}</p>}
      {state === 'expired' && <p className="text-sm text-danger">{COPY.expired}</p>}
      {state === 'unavailable' && <p className="text-sm text-ink-faint">{COPY.unavailable}</p>}
    </div>
  )
}
