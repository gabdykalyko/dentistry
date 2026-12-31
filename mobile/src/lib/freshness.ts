// Whether the free times on a screen can be booked from. They are only as good
// as the server's last answer: a cached list shown without one may be hours old.
export type Freshness = 'fresh' | 'checking' | 'stale'

export function freshness({ answered, failed }: { answered: boolean; failed: boolean }): Freshness {
  if (failed) return 'stale'
  return answered ? 'fresh' : 'checking'
}
