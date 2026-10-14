// A funnel step the server cannot see for itself (EventsController). Fire and
// forget: `keepalive` lets it outlive a page that is being left, and a failure
// is nobody's problem — it is a count, not a booking.
export type ClientEvent = 'slot_opened'

export function track(name: ClientEvent) {
  try {
    void fetch('/events', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name }),
      keepalive: true,
    }).catch(() => undefined)
  } catch {
    // fetch itself missing or refusing: nothing to do
  }
}
