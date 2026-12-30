// What one answer of the sign-in's poll means. The server repeats a confirmed
// sign-in for a minute, so a request lost on the way back (coming back from
// Telegram can drop one) is usually made up by the next. After that minute the
// answer is "expired" although the person did everything in time: `lost` says a
// request has failed since the last answer.
export type PollEnd = 'rejected' | 'expired' | 'lost'

export function pollStep(status: string | null, lost: boolean): { end: PollEnd | null; lost: boolean } {
  if (status === null) return { end: null, lost: true }
  if (status === 'REJECTED') return { end: 'rejected', lost: false }
  if (status === 'EXPIRED') return { end: lost ? 'lost' : 'expired', lost }
  // Still waiting: whatever was dropped before handed nothing out.
  return { end: null, lost: false }
}
