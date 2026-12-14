import { graphql } from '@/api/client'
import { START_TELEGRAM_LOGIN } from '@/api/documents'
import type { StartTelegramLoginMutation, StartTelegramLoginMutationVariables } from '@/api/generated/types'

export type StartedLogin = { token: string; secret: string }

// The bot's @username, from the meta tag Rails puts into the page.
const telegramBot = () => document.querySelector('meta[name="telegram-bot"]')?.getAttribute('content') || null

const randomString = (bytes: number): string => {
  const data = crypto.getRandomValues(new Uint8Array(bytes))
  return btoa(String.fromCharCode(...data)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

// As on the site: the browser makes the token and the secret, and the t.me
// link opens inside the click, before any request, or a popup blocker eats
// it. Called synchronously from the button's handler (lib/session).
export function startTelegramLogin(_device: string | undefined): Promise<StartedLogin | null> {
  const bot = telegramBot()
  if (!bot) return Promise.resolve(null)
  const token = randomString(24) // 32 characters
  const secret = randomString(32)
  window.open(`https://t.me/${bot}?start=login_${token}`, '_blank', 'noopener')

  return graphql<StartTelegramLoginMutation, StartTelegramLoginMutationVariables>(START_TELEGRAM_LOGIN, {
    input: { token, secret },
  }).then(({ startTelegramLogin }) => (startTelegramLogin?.errors.length ? null : { token, secret }))
}
