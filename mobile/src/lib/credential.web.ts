import { graphql, setCsrfToken } from '@/api/client'
import { LOGOUT } from '@/api/documents'
import type { LogoutMutation } from '@/api/generated/types'

// The web build: the session is the Rails cookie (httpOnly, SameSite=Lax),
// shared with the public site. JavaScript never sees it, so only the server
// can say who is signed in (lib/session asks currentUser).
export const COOKIE_SESSION = true

export async function restoreCredential(): Promise<boolean> {
  return false
}

// The cookie arrived with the confirming poll; the page needs its new CSRF token.
export async function keepCredential(answer: { csrfToken?: string | null }): Promise<boolean> {
  setCsrfToken(answer.csrfToken)
  return true
}

// Ends the server session (the cookie), as «Выйти» on the site does, then
// starts the app afresh: signing out resets the Rails session, so the page's
// CSRF token is spent, and a reload is the one way to get a new one (and to
// drop everything the last account had in memory).
export async function forgetCredential() {
  await graphql<LogoutMutation>(LOGOUT).catch(() => undefined)
  window.location.assign('/app')
}

// Unused on the web: the server names the browser from its user agent.
export const DEVICE_LABEL = (_appName: string, _os: string) => undefined
