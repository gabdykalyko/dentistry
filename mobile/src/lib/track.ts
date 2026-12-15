import { API_URL } from '@/api/client'

// A funnel step the server cannot see for itself (EventsController on the
// API). The header marks it as the app's. Fire and forget: a lost count is
// not worth a retry or an error on screen.
export type ClientEvent = 'slot_opened' | 'whatsapp_opened'

export function track(name: ClientEvent) {
  fetch(`${API_URL}/events`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Dentistry-Client': 'mobile' },
    body: JSON.stringify({ name }),
  }).catch(() => undefined)
}
