import { graphql } from '@/api/client'
import { START_TELEGRAM_LOGIN } from '@/api/documents'
import type { StartTelegramLoginMutation, StartTelegramLoginMutationVariables } from '@/api/generated/types'

export type StartedLogin = { token: string; secret: string; url: string; code: string | null }

// A phone has no secure random source the server trusts, so the server makes
// the token and the secret. `showsCode`: the login screen puts the code up
// before Telegram opens. Answers null when sign-in is unavailable.
export async function startTelegramLogin(device: string | undefined): Promise<StartedLogin | null> {
  const started = (
    await graphql<StartTelegramLoginMutation, StartTelegramLoginMutationVariables>(START_TELEGRAM_LOGIN, {
      input: { device, showsCode: true },
    })
  ).startTelegramLogin
  if (!started?.url || !started.token || !started.secret || started.errors.length) return null
  return { token: started.token, secret: started.secret, url: started.url, code: started.code ?? null }
}
