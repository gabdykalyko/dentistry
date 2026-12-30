// What one answer of the sign-in's poll means. The server hands a confirmed
// session out once: if a request was lost on the way back (coming back from
// Telegram can drop one), the next answer is "expired" although the person did
// everything in time. `lost` says a request has failed since the last answer.
export type PollEnd = 'rejected' | 'expired' | 'lost'

export function pollStep(status: string | null, lost: boolean): { end: PollEnd | null; lost: boolean } {
  if (status === null) return { end: null, lost: true }
  if (status === 'REJECTED') return { end: 'rejected', lost: false }
  if (status === 'EXPIRED') return { end: lost ? 'lost' : 'expired', lost }
  // Still waiting: whatever was dropped before handed nothing out.
  return { end: null, lost: false }
}
