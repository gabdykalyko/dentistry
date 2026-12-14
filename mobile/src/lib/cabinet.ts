import type { QueryKey } from '@tanstack/react-query'

import { CABINET } from '@/api/documents'
import type { CabinetQuery } from '@/api/generated/types'
import { keys, useGraphQL } from '@/api/query'
import type { Copy } from '@/lib/copy'
import { useSession } from '@/lib/session'

// A mutation's typed errors, in the person's language: a known code gets its
// own sentence, anything else names the field to look at. The server never
// sends the wording (see the GraphQL rules).
export function describeErrors(errors: ReadonlyArray<{ code: string; field?: string | null }>, copy: Copy): string | null {
  if (!errors.length) return null
  const text = copy.cabinet
  const lines = errors.map((error) => {
    const known = text.errorCodes[error.code]
    if (known) return known
    const field = error.field ? text.fields[error.field] ?? error.field : null
    return field ? `${text.checkField} «${field}»` : text.failed
  })
  return [...new Set(lines)].join('\n')
}

// What a change in the cabinet makes stale: the cabinet itself, who the person
// is (a new profile or clinic makes them a professional), and what patients
// see of them.
export const CABINET_STALE: QueryKey[] = [keys.cabinet, keys.currentUser, keys.myOverview, keys.dentistCards, ['dentist']]

type Cabinet = CabinetQuery

export function useCabinet() {
  const { signedIn } = useSession()
  const query = useGraphQL<Cabinet>(keys.cabinet, CABINET, undefined, { enabled: signedIn })
  return {
    ...query,
    profile: query.data?.currentUser?.dentistProfile ?? null,
    clinics: query.data?.currentUser?.managedClinics ?? [],
    memberships: query.data?.myClinicMemberships ?? [],
  }
}

export type ManagedClinic = NonNullable<CabinetQuery['currentUser']>['managedClinics'][number]
export type Membership = CabinetQuery['myClinicMemberships'][number]
