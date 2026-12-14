import {
  focusManager,
  MutationCache,
  QueryCache,
  QueryClient,
  useMutation,
  useQuery,
  type QueryKey,
  type UseQueryOptions,
} from '@tanstack/react-query'
import { useFocusEffect } from 'expo-router'
import { useCallback, useEffect, useRef } from 'react'
import { AppState, Platform, type AppStateStatus } from 'react-native'

import { graphql, GraphQLError } from '@/api/client'

// Every read from the server goes through TanStack Query: one cache, one place
// for retries and for "the session is gone". Screens never hold server data in
// useState.

// The keys the cache is organised by. A mutation names the keys it makes
// stale, and every screen showing them refetches.
export const keys = {
  currentUser: ['currentUser'],
  appConfig: ['appConfig'],
  incomingRequests: ['incomingRequests'],
  myRequests: ['myRequests'],
  myOverview: ['myDentistOverview'],
  mySchedule: ['mySchedule'],
  services: ['services'],
  cabinet: ['cabinet'],
  specializations: ['specializations'],
  serviceVariants: ['serviceVariants'],
  cities: ['cities'],
  catalogue: ['catalogue'],
  dentistCards: ['dentistCards'],
  dentist: (id: string) => ['dentist', id],
  slots: (dentistProfileId: string, clinicId: string, extra?: unknown) => ['slots', dentistProfileId, clinicId, extra],
} as const

// Set by the session: what to do when the server says the credential is no
// longer good (sign out here, once, rather than on every screen).
let onUnauthenticated: () => void = () => undefined
export function handleUnauthenticated(handler: () => void) {
  onUnauthenticated = handler
}

const unauthenticated = (error: unknown) => error instanceof GraphQLError && error.code === 'UNAUTHENTICATED'

export const queryClient = new QueryClient({
  queryCache: new QueryCache({ onError: (error) => unauthenticated(error) && onUnauthenticated() }),
  mutationCache: new MutationCache({ onError: (error) => unauthenticated(error) && onUnauthenticated() }),
  defaultOptions: {
    queries: {
      // A refused request will not be accepted on a second try.
      retry: (count, error) => !(error instanceof GraphQLError) && count < 2,
      staleTime: 30_000,
    },
  },
})

type QueryOptions<TData> = Omit<UseQueryOptions<TData, Error, TData, QueryKey>, 'queryKey' | 'queryFn'>

// A GraphQL query under a cache key. The variables are part of the key.
export function useGraphQL<TData, TVariables = Record<string, never>>(
  key: QueryKey,
  document: string,
  variables?: TVariables,
  options?: QueryOptions<TData>,
) {
  return useQuery<TData, Error, TData, QueryKey>({
    queryKey: variables === undefined ? key : [...key, variables],
    queryFn: () => graphql<TData, TVariables>(document, variables),
    ...options,
  })
}

// A GraphQL mutation. `invalidates` lists the keys whose data it changes.
export function useGraphQLMutation<TData, TVariables>(document: string, invalidates: QueryKey[] = []) {
  return useMutation<TData, Error, TVariables>({
    mutationFn: (variables) => graphql<TData, TVariables>(document, variables),
    onSettled: () => Promise.all(invalidates.map((queryKey) => queryClient.invalidateQueries({ queryKey }))),
  })
}

// A tab or screen coming back into view refetches what it shows (a request may
// have been answered meanwhile). Skips the first focus: the query has just
// loaded.
export function useRefetchOnFocus(refetch: () => unknown) {
  const first = useRef(true)
  useFocusEffect(
    useCallback(() => {
      if (first.current) {
        first.current = false
        return
      }
      refetch()
    }, [refetch]),
  )
}

// The app returning from the background counts as the window regaining focus,
// so stale queries refetch, as they do in a browser tab.
export function useAppStateFocus() {
  useEffect(() => {
    if (Platform.OS === 'web') return
    const subscription = AppState.addEventListener('change', (state: AppStateStatus) =>
      focusManager.setFocused(state === 'active'),
    )
    return () => subscription.remove()
  }, [])
}
