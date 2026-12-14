// A funnel step the server cannot see for itself (EventsController). Fire and
// forget: `keepalive` lets it outlive a page that is being left, and a failure
// is nobody's problem — it is a count, not a booking.
export type ClientEvent = 'slot_opened' | 'whatsapp_opened'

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

const TRACKED: ReadonlySet<string> = new Set<ClientEvent>(['whatsapp_opened'])

// Links the server rendered with data-track="<event>" (the WhatsApp buttons)
// count their clicks. The link itself works the same without JavaScript.
export function enableTrackedLinks() {
  document.addEventListener('click', (event) => {
    const link = (event.target as HTMLElement | null)?.closest<HTMLElement>('[data-track]')
    const name = link?.dataset.track
    if (name && TRACKED.has(name)) track(name as ClientEvent)
  })
}
