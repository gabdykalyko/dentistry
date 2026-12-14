import * as SecureStore from 'expo-secure-store'

import { setBearer } from '@/api/client'

// iOS and Android: the JWT from the Telegram sign-in lives in the keychain /
// keystore, never in AsyncStorage: it is a credential, and an app backup should
// not carry it. The web build has credential.web.ts and a cookie instead.
const TOKEN_KEY = 'dentistry.token'

// False here: the session is the token. True on the web, where the session is
// a cookie JavaScript cannot see, and only the server can say who is signed in.
export const COOKIE_SESSION = false

// Reads the stored token into the API client; answers whether there was one.
export async function restoreCredential(): Promise<boolean> {
  const token = await SecureStore.getItemAsync(TOKEN_KEY).catch(() => null)
  setBearer(token)
  return Boolean(token)
}

// Keeps what a confirmed sign-in handed over.
export async function keepCredential(answer: { token?: string | null }): Promise<boolean> {
  if (!answer.token) return false
  await SecureStore.setItemAsync(TOKEN_KEY, answer.token)
  setBearer(answer.token)
  return true
}

export async function forgetCredential() {
  setBearer(null)
  await SecureStore.deleteItemAsync(TOKEN_KEY).catch(() => undefined)
}

// What the bot shows as the device asking to sign in.
export const DEVICE_LABEL = (appName: string, os: string): string | undefined => `${appName}, ${os === 'ios' ? 'iPhone' : 'Android'}`
