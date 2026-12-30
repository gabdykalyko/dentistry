import React from 'react'
import { usePollTelegramLoginMutation, useStartTelegramLoginMutation } from '@shared/api/hooks'
import { SIGNED_IN_EVENT } from '@shared/lib/signed-in'
import type { PollTelegramLoginMutation } from '@shared/api/generated/types'

const POLL_MS = 2000
const TIMEOUT_MS = 10 * 60 * 1000

export type TelegramLoginState = 'idle' | 'waiting' | 'done' | 'rejected' | 'expired' | 'unavailable'
export type TelegramLoginUser = NonNullable<PollTelegramLoginMutation['pollTelegramLogin']>['user']

// The bot's @username, from a meta tag the layout renders: the t.me link has to
// open inside the click, before any request, or a popup blocker eats it.
export const telegramBot = (): string | null =>
  (typeof document !== 'undefined' && document.querySelector('meta[name="telegram-bot"]')?.getAttribute('content')) ||
  null

const randomString = (bytes: number): string => {
  const data = crypto.getRandomValues(new Uint8Array(bytes))
  return btoa(String.fromCharCode(...data)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

// Signing in replaced the session's CSRF token; mutations after this one read
// it from the meta tag, so it is swapped there.
const applyCsrfToken = (token: string | null | undefined) => {
  if (!token) return
  document.querySelector('meta[name="csrf-token"]')?.setAttribute('content', token)
}

/**
 * "Войти через Telegram": a random token goes into the t.me link and a secret
 * stays here; the page shows a code, the bot asks the person to press it, and
 * polling collects the session (the cookie arrives with the confirming answer).
 */
export function useTelegramLogin(onSignedIn: (user: TelegramLoginUser) => void) {
  const [state, setState] = React.useState<TelegramLoginState>(telegramBot() ? 'idle' : 'unavailable')
  const [link, setLink] = React.useState<string | null>(null)
  const [code, setCode] = React.useState<string | null>(null)
  const timer = React.useRef<number | null>(null)
  const onSignedInRef = React.useRef(onSignedIn)
  const [start] = useStartTelegramLoginMutation()
  const [poll] = usePollTelegramLoginMutation()

  React.useEffect(() => {
    onSignedInRef.current = onSignedIn
  }, [onSignedIn])

  const stop = React.useCallback(() => {
    if (timer.current) window.clearTimeout(timer.current)
    timer.current = null
  }, [])

  React.useEffect(() => stop, [stop])

  const cancel = React.useCallback(() => {
    stop()
    setState('idle')
  }, [stop])

  const begin = React.useCallback(async () => {
    const bot = telegramBot()
    if (!bot) return setState('unavailable')
    stop()
    const token = randomString(24) // 32 characters
    const secret = randomString(32)
    const url = `https://t.me/${bot}?start=login_${token}`
    setLink(null)
    setCode(null)
    setState('waiting')

    try {
      const started = await start({ input: { token, secret } }).unwrap()
      if (started.startTelegramLogin?.errors?.length) return setState('unavailable')
      // Telegram opens from a link under the code, not by itself: on a phone
      // it covers this page before the person could read the number.
      setCode(started.startTelegramLogin?.code ?? null)
      setLink(url)
    } catch {
      return setState('unavailable')
    }

    const startedAt = Date.now()
    const tick = async () => {
      if (Date.now() - startedAt > TIMEOUT_MS) return setState('expired')
      try {
        const answer = (await poll({ input: { token, secret } }).unwrap()).pollTelegramLogin
        if (answer?.status === 'CONFIRMED') {
          applyCsrfToken(answer.csrfToken)
          setState('done')
          window.dispatchEvent(new Event(SIGNED_IN_EVENT))
          onSignedInRef.current(answer.user)
          return
        }
        if (answer?.status === 'REJECTED') return setState('rejected')
        if (answer?.status === 'EXPIRED') return setState('expired')
      } catch {
        // A phone coming back from Telegram can drop a request: keep asking.
      }
      timer.current = window.setTimeout(tick, POLL_MS)
    }
    timer.current = window.setTimeout(tick, POLL_MS)
  }, [poll, start, stop])

  return { state, link, code, begin, cancel }
}
