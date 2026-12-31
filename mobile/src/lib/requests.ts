import { useCallback, useMemo } from 'react'

import { INCOMING_REQUESTS, MY_REQUESTS, UPDATE_REQUEST_STATUS } from '@/api/documents'
import type {
  IncomingRequestsQuery,
  MyRequestsQuery,
  UpdateRequestStatusMutation,
  UpdateRequestStatusMutationVariables,
} from '@/api/generated/types'
import { NetworkError } from '@/api/client'
import { keys, useGraphQL, useGraphQLMutation } from '@/api/query'
import { succeeded } from '@/lib/haptics'
import { useSession } from '@/lib/session'

export type IncomingRequest = IncomingRequestsQuery['incomingAppointmentRequests'][number]
export type Visit = MyRequestsQuery['myAppointmentRequests'][number]

// Pending first, because those are the ones waiting on this person; then by
// time, soonest first.
const ORDER = ['pending', 'confirmed', 'completed', 'no_show', 'rejected', 'cancelled']
const sorted = (requests: IncomingRequest[]) =>
  [...requests].sort(
    (a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status) || a.requestedAt.localeCompare(b.requestedAt),
  )

// The inbox for whoever is signed in: their own requests as a dentist and every
// request at the clinics they manage, as the server decides.
export function useIncomingRequests() {
  const { signedIn, copy } = useSession()
  const query = useGraphQL<IncomingRequestsQuery>(keys.incomingRequests, INCOMING_REQUESTS, undefined, {
    enabled: signedIn,
  })
  const requests = useMemo(() => sorted(query.data?.incomingAppointmentRequests ?? []), [query.data])
  const error = query.isError ? (query.error instanceof NetworkError ? copy.errors.network : copy.loadFailed) : null

  const { refetch } = query
  const reload = useCallback(() => void refetch(), [refetch])
  return { requests, loading: query.isFetching, error, reload }
}

// The patient's own requests and visits, latest first.
export function useMyVisits() {
  const { signedIn } = useSession()
  const query = useGraphQL<MyRequestsQuery>(keys.myRequests, MY_REQUESTS, undefined, { enabled: signedIn })
  const visits = useMemo(
    () => [...(query.data?.myAppointmentRequests ?? [])].sort((a, b) => b.requestedAt.localeCompare(a.requestedAt)),
    [query.data],
  )
  const { refetch } = query
  const reload = useCallback(() => void refetch(), [refetch])
  return { visits, loading: query.isFetching, failed: query.isError && !query.data, reload }
}

// Confirm, reject, complete or cancel. `change` answers an error message, or
// null when the server accepted the change; both request lists refetch.
export function useUpdateStatus(failed: string) {
  const mutation = useGraphQLMutation<UpdateRequestStatusMutation, UpdateRequestStatusMutationVariables>(
    UPDATE_REQUEST_STATUS,
    [keys.incomingRequests, keys.myRequests],
  )
  const change = async (id: string, status: string): Promise<string | null> => {
    try {
      const data = await mutation.mutateAsync({ input: { id, status } })
      const errors = data.updateAppointmentStatus?.errors ?? []
      if (errors.length) return errors[0].message ?? failed
      succeeded()
      return null
    } catch {
      return failed
    }
  }
  return { change, busy: mutation.isPending }
}
