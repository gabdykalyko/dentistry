import * as SecureStore from 'expo-secure-store'
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'

import { graphql, GraphQLError, NetworkError } from '@/api/client'
import {
  CODE_CHANNEL,
  CURRENT_USER,
  DELETE_ACCOUNT,
  LOGIN_USER,
  LOGIN_WITH_PHONE_CODE,
  REQUEST_PHONE_CODE,
} from '@/api/documents'
import type {
  CodeChannelQuery,
  CurrentUserQuery,
  DeleteAccountMutation,
  LoginUserMutation,
  LoginUserMutationVariables,
  LoginWithPhoneCodeMutation,
  LoginWithPhoneCodeMutationVariables,
  RequestPhoneCodeMutation,
  RequestPhoneCodeMutationVariables,
} from '@/api/generated/types'
import { copyFor, deviceLocale, type Copy, type Locale } from '@/lib/copy'
import { obtainPushToken, registerPushDevice, unregisterPushDevice } from '@/lib/push'

// The token lives in the keychain / keystore, never in AsyncStorage: it is a
// credential, and an app backup should not carry it.
const TOKEN_KEY = 'dentistry.token'
// The push token this phone registered, kept so sign-out can take it back.
const PUSH_TOKEN_KEY = 'dentistry.pushToken'

export type CurrentUser = NonNullable<CurrentUserQuery['currentUser']>

type Session = {
  ready: boolean
  token: string | null
  user: CurrentUser | null
  // A dentist or a clinic admin: sees the inbox, the schedule and the cases.
  isProfessional: boolean
  locale: Locale
  copy: Copy
  signIn: (phone: string, password: string) => Promise<string | null>
  // Asks for a code; answers an error message, or where the code went.
  requestCode: (phone: string) => Promise<{ error: string | null; channel: string }>
  signInWithCode: (phone: string, code: string) => Promise<string | null>
  // Takes a token the server handed over another way (a booking that created
  // the patient's account).
  adopt: (token: string) => Promise<void>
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

  const describe = useCallback(
    (failure: unknown) => (failure instanceof NetworkError ? copy.errors.network : copy.errors.generic),
    [copy],
  )

  const keep = useCallback(async (newToken: string) => {
    await SecureStore.setItemAsync(TOKEN_KEY, newToken)
    setToken(newToken)
  }, [])

  const requestCode = useCallback(
    async (phone: string) => {
      try {
        const [sent, where] = await Promise.all([
          graphql<RequestPhoneCodeMutation, RequestPhoneCodeMutationVariables>(REQUEST_PHONE_CODE, { input: { phone } }),
          graphql<CodeChannelQuery>(CODE_CHANNEL),
        ])
        const code = sent.requestPhoneVerification?.errors[0]?.code
        return { error: code ? copy.errors[code] ?? copy.errors.generic : null, channel: where.codeChannel }
      } catch (failure) {
        return { error: describe(failure), channel: 'sms' }
      }
    },
    [copy, describe],
  )

  const signInWithCode = useCallback(
    async (phone: string, code: string) => {
      try {
        const data = await graphql<LoginWithPhoneCodeMutation, LoginWithPhoneCodeMutationVariables>(
          LOGIN_WITH_PHONE_CODE,
          { input: { phone, code } },
        )
        const result = data.loginWithPhoneCode
        const failure = result?.errors[0]?.code
        if (failure || !result?.token) return copy.errors[failure ?? 'generic'] ?? copy.errors.generic

        await keep(result.token)
        return null
      } catch (failure) {
        return describe(failure)
      }
    },
    [copy, describe, keep],
  )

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

        await keep(result.token)
        return null
      } catch (failure) {
        return describe(failure)
      }
    },
    [copy, describe, keep],
  )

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
      signIn,
      requestCode,
      signInWithCode,
      adopt: keep,
      signOut,
      deleteAccount,
    }),
    [ready, token, user, locale, copy, signIn, requestCode, signInWithCode, keep, signOut, deleteAccount],
  )

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
}

export function useSession(): Session {
  const session = useContext(SessionContext)
  if (!session) throw new Error('useSession outside SessionProvider')
  return session
}
