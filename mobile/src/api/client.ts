import Constants from 'expo-constants'

// The API this build talks to: EXPO_PUBLIC_API_URL when set (a phone on the
// same network as the dev server needs the computer's LAN address, not
// localhost), otherwise the dev server on the machine running Metro.
const devHost = Constants.expoConfig?.hostUri?.split(':')[0] ?? 'localhost'
export const API_URL = process.env.EXPO_PUBLIC_API_URL ?? `http://${devHost}:3001`

export class NetworkError extends Error {}

// A GraphQL-level error, with the server's code (`UNAUTHENTICATED`, `FORBIDDEN`)
// so callers branch on the code rather than on the wording.
export class GraphQLError extends Error {
  constructor(
    message: string,
    readonly code?: string,
  ) {
    super(message)
  }
}

// The phone apps' credential: the JWT from the Telegram sign-in, kept in the
// keychain by lib/session and handed here, so no screen carries it around.
// The web build has its own client.web.ts, which rides the cookie session.
let bearer: string | null = null

export function setBearer(token: string | null) {
  bearer = token
}

// The phones have no cookie session, so no CSRF token (the web build's
// client.web.ts keeps one). Here for the same shape on every platform.
export function setCsrfToken(_token: string | null | undefined) {}

// Headers for any request to the API: the Bearer token, and the header that
// marks the app as an API client, so signing in (before there is a token) is
// not refused for want of a CSRF token. See GraphqlController.
export function authHeaders(): Record<string, string> {
  return { 'X-Dentistry-Client': 'mobile', ...(bearer ? { Authorization: `Bearer ${bearer}` } : {}) }
}

// One POST to /graphql. GraphQL-level errors (the `errors` array, not a
// mutation's typed errors) are thrown: they mean the request itself was wrong
// or unauthorised.
export async function graphql<TData, TVariables = Record<string, never>>(
  document: string,
  variables?: TVariables,
): Promise<TData> {
  let response: Response
  try {
    response = await fetch(`${API_URL}/graphql`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...authHeaders() },
      body: JSON.stringify({ query: document, variables: variables ?? {} }),
    })
  } catch {
    throw new NetworkError('network')
  }

  return readGraphQL<TData>(response)
}

export async function readGraphQL<TData>(response: Response): Promise<TData> {
  const body = (await response.json()) as {
    data?: TData
    errors?: Array<{ message: string; extensions?: { code?: string } }>
  }
  const [first] = body.errors ?? []
  if (first) throw new GraphQLError(first.message, first.extensions?.code)
  if (!body.data) throw new Error('empty response')

  return body.data
}
