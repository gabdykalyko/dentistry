import { useCallback, useEffect, useState } from 'react'

import { graphql, GraphQLError, NetworkError } from '@/api/client'
import { INCOMING_REQUESTS, UPDATE_REQUEST_STATUS } from '@/api/documents'
import type {
  IncomingRequestsQuery,
  UpdateRequestStatusMutation,
  UpdateRequestStatusMutationVariables,
} from '@/api/generated/types'
import { useSession } from '@/lib/session'

export type IncomingRequest = IncomingRequestsQuery['incomingAppointmentRequests'][number]

// Pending first, because those are the ones waiting on this person; then by
// time, soonest first.
const ORDER = ['pending', 'confirmed', 'completed', 'rejected', 'cancelled']
const sorted = (requests: IncomingRequest[]) =>
  [...requests].sort(
    (a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status) || a.requestedAt.localeCompare(b.requestedAt),
  )

// The inbox for whoever is signed in: their own requests as a dentist and every
// request at the clinics they manage, as the server decides.
export function useIncomingRequests() {
  const { token, copy, signOut } = useSession()
  const [requests, setRequests] = useState<IncomingRequest[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const load = useCallback(async () => {
    setLoading(true)
    try {
      const data = await graphql<IncomingRequestsQuery>(INCOMING_REQUESTS, undefined, token)
      setRequests(sorted(data.incomingAppointmentRequests))
      setError(null)
    } catch (failure) {
      // A token the server no longer accepts means signing in again.
      if (failure instanceof GraphQLError && failure.code === 'UNAUTHENTICATED') await signOut()
      setError(failure instanceof NetworkError ? copy.errors.network : copy.loadFailed)
    } finally {
      setLoading(false)
    }
  }, [token, copy, signOut])

  useEffect(() => {
    load()
  }, [load])

  return { requests, loading, error, reload: load }
}

// Returns an error message, or null when the server accepted the change.
export async function updateStatus(token: string | null, id: string, status: string, failed: string) {
  try {
    const data = await graphql<UpdateRequestStatusMutation, UpdateRequestStatusMutationVariables>(
      UPDATE_REQUEST_STATUS,
      { input: { id, status } },
      token,
    )
    const errors = data.updateAppointmentStatus?.errors ?? []
    return errors.length ? errors[0].message ?? failed : null
  } catch {
    return failed
  }
}
