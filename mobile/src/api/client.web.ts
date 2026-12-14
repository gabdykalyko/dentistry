// The web build under /app: same origin as the Rails site, so it rides the
// site's cookie session (httpOnly, SameSite=Lax) and sends the CSRF token Rails
// put into the page (AppShellController). No token is ever visible to
// JavaScript here, and nothing goes to localStorage. The phone apps use
// client.ts and a Bearer token instead.

export const API_URL = ''

export class NetworkError extends Error {}

export class GraphQLError extends Error {
  constructor(
    message: string,
    readonly code?: string,
  ) {
    super(message)
  }
}

// The cookie is the credential; there is no bearer to set.
export function setBearer(_token: string | null) {}

const csrfMeta = () => document.querySelector('meta[name="csrf-token"]')

// Signing in replaces the session's CSRF token (Devise); the confirming poll
// hands the new one over and it goes back into the page.
export function setCsrfToken(token: string | null | undefined) {
  if (token) csrfMeta()?.setAttribute('content', token)
}

export function authHeaders(): Record<string, string> {
  const token = csrfMeta()?.getAttribute('content')
  return token ? { 'X-CSRF-Token': token } : {}
}

export async function graphql<TData, TVariables = Record<string, never>>(
  document: string,
  variables?: TVariables,
): Promise<TData> {
  let response: Response
  try {
    response = await fetch('/graphql', {
      method: 'POST',
      credentials: 'include',
      headers: { 'Content-Type': 'application/json', ...authHeaders() },
      body: JSON.stringify({ query: document, variables: variables ?? {} }),
    })
  } catch {
    throw new NetworkError('network')
  }

  return readGraphQL<TData>(response)
}

export async function readGraphQL<TData>(response: Response): Promise<TData> {
  // Rails refuses a stale CSRF token with 422: the session it belonged to has
  // ended (signed out in another tab, expired). Treated as signed out.
  if (response.status === 422) throw new GraphQLError('session ended', 'UNAUTHENTICATED')
  const body = (await response.json()) as {
    data?: TData
    errors?: Array<{ message: string; extensions?: { code?: string } }>
  }
  const [first] = body.errors ?? []
  if (first) throw new GraphQLError(first.message, first.extensions?.code)
  if (!body.data) throw new Error('empty response')

  return body.data
}
