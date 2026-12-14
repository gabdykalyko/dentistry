import { Linking } from 'react-native'

import { graphql } from '@/api/client'
import { START_TELEGRAM_LOGIN } from '@/api/documents'
import type { StartTelegramLoginMutation, StartTelegramLoginMutationVariables } from '@/api/generated/types'

export type StartedLogin = { token: string; secret: string }

// A phone has no secure random source the server trusts, so the server makes
// the token and the secret; then the app opens the t.me link. Answers what to
// poll with, or null when sign-in is unavailable.
export async function startTelegramLogin(device: string | undefined): Promise<StartedLogin | null> {
  const started = (
    await graphql<StartTelegramLoginMutation, StartTelegramLoginMutationVariables>(START_TELEGRAM_LOGIN, {
      input: { device },
    })
  ).startTelegramLogin
  if (!started?.url || !started.token || !started.secret || started.errors.length) return null
  await Linking.openURL(started.url)
  return { token: started.token, secret: started.secret }
}
