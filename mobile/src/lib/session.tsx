import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { Platform } from 'react-native'

import { graphql, NetworkError } from '@/api/client'
import { CURRENT_USER, DELETE_ACCOUNT, LOGOUT_USER, POLL_TELEGRAM_LOGIN } from '@/api/documents'
import type {
  CurrentUserQuery,
  DeleteAccountMutation,
  LogoutUserMutation,
  PollTelegramLoginMutation,
  PollTelegramLoginMutationVariables,
} from '@/api/generated/types'
import { handleUnauthenticated, keys, queryClient, useGraphQL } from '@/api/query'
import { copyFor, deviceLocale, type Copy, type Locale } from '@/lib/copy'
import { DEVICE_LABEL, forgetCredential, keepCredential, restoreCredential } from '@/lib/credential'
import { registerThisDevice, unregisterThisDevice } from '@/lib/push'
import { startTelegramLogin } from '@/lib/telegram'

export type CurrentUser = NonNullable<CurrentUserQuery['currentUser']>

// How a Telegram sign-in ended, for the login screen to say.
export type TelegramOutcome = 'signedIn' | 'rejected' | 'expired' | 'cancelled' | 'unavailable' | 'network'

const POLL_MS = 2000
const TIMEOUT_MS = 10 * 60 * 1000
const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms))

type Session = {
  ready: boolean
  signedIn: boolean
  // Signed in, and the server has not yet said who: the tabs wait for it.
  userLoading: boolean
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
  const [restored, setRestored] = useState(false)
  const [hasCredential, setHasCredential] = useState(false)
  const locale = deviceLocale()
  const copy = copyFor(locale)

  useEffect(() => {
    restoreCredential()
      .then(setHasCredential)
      .finally(() => setRestored(true))
  }, [])

  // Who is signed in decides which tabs exist: known once the keychain has
  // been read, so nothing waits for the server.
  const asking = restored && hasCredential
  const current = useGraphQL<CurrentUserQuery>(keys.currentUser, CURRENT_USER, undefined, { enabled: asking })
  const user = asking ? (current.data?.currentUser ?? null) : null
  const signedIn = hasCredential
  const userLoading = asking && current.isLoading
  const ready = restored

  // Forget the session here and everything cached for it.
  const drop = useCallback(async () => {
    await forgetCredential()
    setHasCredential(false)
    queryClient.clear()
  }, [])

  // A credential the server no longer accepts is dropped here, once, rather
  // than on every screen.
  useEffect(() => handleUnauthenticated(() => void drop()), [drop])

  useEffect(() => {
    if (signedIn) registerThisDevice(copy.inbox, locale)
  }, [signedIn, locale, copy])

  // Bumped to stop a waiting sign-in (cancel, or a new one).
  const attempt = useRef(0)

  const cancelTelegram = useCallback(() => {
    attempt.current += 1
  }, [])

  const signInWithTelegram = useCallback(async (): Promise<TelegramOutcome> => {
    const mine = ++attempt.current
    try {
      const started = await startTelegramLogin(DEVICE_LABEL(copy.appName, Platform.OS))
      if (!started) return 'unavailable'

      const input = started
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
        if (answer?.status === 'CONFIRMED') {
          if (!(await keepCredential(answer))) return 'unavailable'
          setHasCredential(true)
          await queryClient.invalidateQueries()
          return 'signedIn'
        }
        if (answer?.status === 'REJECTED') return 'rejected'
        if (answer?.status === 'EXPIRED') return 'expired'
      }
      return 'expired'
    } catch (failure) {
      return failure instanceof NetworkError ? 'network' : 'unavailable'
    }
  }, [copy])

  // The phone stops receiving this account's requests before the token goes,
  // and the server revokes the token (JwtDenylist): forgetting it here alone
  // would leave a copy of it working for the rest of its 30 days. Offline,
  // the phone still forgets it.
  const signOut = useCallback(async () => {
    await unregisterThisDevice()
    await graphql<LogoutUserMutation>(LOGOUT_USER).catch(() => undefined)
    await drop()
  }, [drop])

  const deleteAccount = useCallback(async () => {
    if (!signedIn) return null
    const data = await graphql<DeleteAccountMutation>(DELETE_ACCOUNT).catch(() => null)
    const outcome = data?.deleteAccount?.outcome ?? null
    if (outcome === 'deleted') {
      await unregisterThisDevice()
      await drop()
    }
    return outcome
  }, [signedIn, drop])

  const value = useMemo(
    () => ({
      ready,
      signedIn,
      userLoading,
      user,
      isProfessional: Boolean(user?.dentistProfile || user?.managedClinics.length),
      locale,
      copy,
      signInWithTelegram,
      cancelTelegram,
      signOut,
      deleteAccount,
    }),
    [ready, signedIn, userLoading, user, locale, copy, signInWithTelegram, cancelTelegram, signOut, deleteAccount],
  )

  // Nothing renders before the keychain has been read: a screen that sends a
  // signed-out person to /login must not do so for someone who is signed in.
  return <SessionContext.Provider value={value}>{ready ? children : null}</SessionContext.Provider>
}

export function useSession(): Session {
  const session = useContext(SessionContext)
  if (!session) throw new Error('useSession outside SessionProvider')
  return session
}
