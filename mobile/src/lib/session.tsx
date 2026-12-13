import * as SecureStore from 'expo-secure-store'
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { Linking, Platform } from 'react-native'

import { graphql, GraphQLError, NetworkError } from '@/api/client'
import { CURRENT_USER, DELETE_ACCOUNT, POLL_TELEGRAM_LOGIN, START_TELEGRAM_LOGIN } from '@/api/documents'
import type {
  CurrentUserQuery,
  DeleteAccountMutation,
  PollTelegramLoginMutation,
  PollTelegramLoginMutationVariables,
  StartTelegramLoginMutation,
  StartTelegramLoginMutationVariables,
} from '@/api/generated/types'
import { copyFor, deviceLocale, type Copy, type Locale } from '@/lib/copy'
import { obtainPushToken, registerPushDevice, unregisterPushDevice } from '@/lib/push'

// The token lives in the keychain / keystore, never in AsyncStorage: it is a
// credential, and an app backup should not carry it.
const TOKEN_KEY = 'dentistry.token'
// The push token this phone registered, kept so sign-out can take it back.
const PUSH_TOKEN_KEY = 'dentistry.pushToken'

export type CurrentUser = NonNullable<CurrentUserQuery['currentUser']>

// How a Telegram sign-in ended, for the login screen to say.
export type TelegramOutcome = 'signedIn' | 'rejected' | 'expired' | 'cancelled' | 'unavailable' | 'network'

const POLL_MS = 2000
const TIMEOUT_MS = 10 * 60 * 1000
const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms))

type Session = {
  ready: boolean
  token: string | null
  user: CurrentUser | null
  // A dentist or a clinic admin: sees the inbox, the schedule and the cases.
  isProfessional: boolean
  locale: Locale
  copy: Copy
  // Beta: the only way in. Opens the bot in Telegram and waits (polling) until
  // the person confirms there; resolves with how it ended.
  signInWithTelegram: () => Promise<TelegramOutcome>
  // Stops a sign-in that is waiting.
  cancelTelegram: () => void
  signOut: () => Promise<void>
  // Deletes a patient's account (and forgets it here), or files a
  // professional's request. Answers "deleted", "requested" or null on failure.
  deleteAccount: () => Promise<string | null>
}

const SessionContext = createContext<Session | null>(null)

export function SessionProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false)
  const [token, setToken] = useState<string | null>(null)
  const [user, setUser] = useState<CurrentUser | null>(null)
  const locale = deviceLocale()
  const copy = copyFor(locale)

  useEffect(() => {
    SecureStore.getItemAsync(TOKEN_KEY)
      .then(setToken)
      .finally(() => setReady(true))
  }, [])

  // Who is signed in decides which tabs exist. A token the server no longer
  // accepts is dropped here, once, rather than on every screen.
  useEffect(() => {
    if (!token) {
      setUser(null)
      return
    }
    graphql<CurrentUserQuery>(CURRENT_USER, undefined, token)
      .then((data) => setUser(data.currentUser))
      .catch(async (failure) => {
        if (failure instanceof GraphQLError && failure.code === 'UNAUTHENTICATED') {
          await SecureStore.deleteItemAsync(TOKEN_KEY)
          setToken(null)
        }
      })
  }, [token])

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

  const keep = useCallback(async (newToken: string) => {
    await SecureStore.setItemAsync(TOKEN_KEY, newToken)
    setToken(newToken)
  }, [])

  // Bumped to stop a waiting sign-in (cancel, or a new one).
  const attempt = useRef(0)

  const cancelTelegram = useCallback(() => {
    attempt.current += 1
  }, [])

  const signInWithTelegram = useCallback(async (): Promise<TelegramOutcome> => {
    const mine = ++attempt.current
    try {
      const started = (
        await graphql<StartTelegramLoginMutation, StartTelegramLoginMutationVariables>(START_TELEGRAM_LOGIN, {
          input: { device: `${copy.appName}, ${Platform.OS === 'ios' ? 'iPhone' : 'Android'}` },
        })
      ).startTelegramLogin
      if (!started?.url || !started.token || !started.secret || started.errors.length) return 'unavailable'
      await Linking.openURL(started.url)

      const input = { token: started.token, secret: started.secret }
      const startedAt = Date.now()
      while (Date.now() - startedAt < TIMEOUT_MS) {
        await sleep(POLL_MS)
        if (attempt.current !== mine) return 'cancelled'
        const answer = await graphql<PollTelegramLoginMutation, PollTelegramLoginMutationVariables>(
          POLL_TELEGRAM_LOGIN,
          { input },
        )
          .then((data) => data.pollTelegramLogin)
          // Coming back from Telegram can drop a request: ask again next time.
          .catch(() => null)
        if (answer?.status === 'CONFIRMED' && answer.token) {
          await keep(answer.token)
          return 'signedIn'
        }
        if (answer?.status === 'REJECTED') return 'rejected'
        if (answer?.status === 'EXPIRED') return 'expired'
      }
      return 'expired'
    } catch (failure) {
      return failure instanceof NetworkError ? 'network' : 'unavailable'
    }
  }, [copy, keep])

  // The phone stops receiving this account's requests before the token goes.
  const signOut = useCallback(async () => {
    const pushToken = await SecureStore.getItemAsync(PUSH_TOKEN_KEY)
    if (token && pushToken) await unregisterPushDevice(token, pushToken).catch(() => undefined)

    await SecureStore.deleteItemAsync(PUSH_TOKEN_KEY)
    await SecureStore.deleteItemAsync(TOKEN_KEY)
    setToken(null)
  }, [token])

  const deleteAccount = useCallback(async () => {
    if (!token) return null
    const data = await graphql<DeleteAccountMutation>(DELETE_ACCOUNT, undefined, token).catch(() => null)
    const outcome = data?.deleteAccount?.outcome ?? null
    if (outcome === 'deleted') {
      await SecureStore.deleteItemAsync(PUSH_TOKEN_KEY)
      await SecureStore.deleteItemAsync(TOKEN_KEY)
      setToken(null)
    }
    return outcome
  }, [token])

  const value = useMemo(
    () => ({
      ready,
      token,
      user,
      isProfessional: Boolean(user?.dentistProfile || user?.managedClinics.length),
      locale,
      copy,
      signInWithTelegram,
      cancelTelegram,
      signOut,
      deleteAccount,
    }),
    [ready, token, user, locale, copy, signInWithTelegram, cancelTelegram, signOut, deleteAccount],
  )

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
}

export function useSession(): Session {
  const session = useContext(SessionContext)
  if (!session) throw new Error('useSession outside SessionProvider')
  return session
}
