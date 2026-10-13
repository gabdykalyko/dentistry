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

// One POST to /graphql with the Bearer token. GraphQL-level errors (the
// `errors` array, not a mutation's typed errors) are thrown: they mean the
// request itself was wrong or unauthorised.
export async function graphql<TData, TVariables = Record<string, never>>(
  document: string,
  variables?: TVariables,
  token?: string | null,
): Promise<TData> {
  let response: Response
  try {
    response = await fetch(`${API_URL}/graphql`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        // Marks the app as an API client, so signing in (before there is a
        // token) is not refused for want of a CSRF token. See GraphqlController.
        'X-Dentistry-Client': 'mobile',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify({ query: document, variables: variables ?? {} }),
    })
  } catch {
    throw new NetworkError('network')
  }

  const body = (await response.json()) as {
    data?: TData
    errors?: Array<{ message: string; extensions?: { code?: string } }>
  }
  const [first] = body.errors ?? []
  if (first) throw new GraphQLError(first.message, first.extensions?.code)
  if (!body.data) throw new Error('empty response')

  return body.data
}
