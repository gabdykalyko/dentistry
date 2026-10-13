import * as SecureStore from 'expo-secure-store'
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'

import { graphql, NetworkError } from '@/api/client'
import { LOGIN_USER } from '@/api/documents'
import type { LoginUserMutation, LoginUserMutationVariables } from '@/api/generated/types'
import { copyFor, deviceLocale, type Copy, type Locale } from '@/lib/copy'
import { obtainPushToken, registerPushDevice, unregisterPushDevice } from '@/lib/push'

// The token lives in the keychain / keystore, never in AsyncStorage: it is a
// credential, and an app backup should not carry it.
const TOKEN_KEY = 'dentistry.token'
// The push token this phone registered, kept so sign-out can take it back.
const PUSH_TOKEN_KEY = 'dentistry.pushToken'

type Session = {
  ready: boolean
  token: string | null
  locale: Locale
  copy: Copy
  signIn: (phone: string, password: string) => Promise<string | null>
  signOut: () => Promise<void>
}

const SessionContext = createContext<Session | null>(null)

export function SessionProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false)
  const [token, setToken] = useState<string | null>(null)
  const locale = deviceLocale()
  const copy = copyFor(locale)

  useEffect(() => {
    SecureStore.getItemAsync(TOKEN_KEY)
      .then(setToken)
      .finally(() => setReady(true))
  }, [])

  // Whenever someone is signed in, make sure this phone is registered for push.
  // Repeated on every launch: it refreshes the token's owner and last-seen
  // time, and picks up a permission granted later in the system settings.
  useEffect(() => {
    if (!token) return

    obtainPushToken(copy.inbox).then(async (pushToken) => {
      if (!pushToken) return
      try {
        await registerPushDevice(token, pushToken, locale)
        await SecureStore.setItemAsync(PUSH_TOKEN_KEY, pushToken)
      } catch {
        // Push is a convenience; the inbox works without it.
      }
    })
  }, [token, locale, copy])

  // Returns an error message to show, or null when signed in.
  const signIn = useCallback(
    async (phone: string, password: string) => {
      try {
        const data = await graphql<LoginUserMutation, LoginUserMutationVariables>(LOGIN_USER, {
          input: { phone, password },
        })
        const result = data.loginUser
        const code = result?.errors[0]?.code
        if (code || !result?.token) return copy.errors[code ?? 'generic'] ?? copy.errors.generic

        await SecureStore.setItemAsync(TOKEN_KEY, result.token)
        setToken(result.token)
        return null
      } catch (error) {
        return error instanceof NetworkError ? copy.errors.network : copy.errors.generic
      }
    },
    [copy],
  )

  // The phone stops receiving this account's requests before the token goes.
  const signOut = useCallback(async () => {
    const pushToken = await SecureStore.getItemAsync(PUSH_TOKEN_KEY)
    if (token && pushToken) await unregisterPushDevice(token, pushToken).catch(() => undefined)

    await SecureStore.deleteItemAsync(PUSH_TOKEN_KEY)
    await SecureStore.deleteItemAsync(TOKEN_KEY)
    setToken(null)
  }, [token])

  const value = useMemo(
    () => ({ ready, token, locale, copy, signIn, signOut }),
    [ready, token, locale, copy, signIn, signOut],
  )

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
}

export function useSession(): Session {
  const session = useContext(SessionContext)
  if (!session) throw new Error('useSession outside SessionProvider')
  return session
}
