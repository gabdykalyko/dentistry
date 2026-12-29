import '@hotwired/turbo-rails'
import React from 'react'
import ReactDOM from 'react-dom/client'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { AuthMenu } from '@widgets/AuthMenu'
import { enableCalendar } from '@shared/lib/calendar'
import { enableNearButtons } from '@shared/lib/near'
import { enableSlotStrips, revealSlotStrips } from '@shared/lib/slot-strip'
import { enablePrintButtons } from '@shared/lib/print'
import { enableTrackedLinks } from '@shared/lib/track'

const StoreProvider = React.lazy(() => import('@app/providers/StoreProvider'))

type Island = React.FC<Record<string, unknown>>

// Public pages are HTML rendered by Rails. The few genuinely interactive bits —
// the auth dialogs, the booking form — are mounted into placeholders the server
// leaves behind, so a page still means something without JavaScript.
//
// AuthMenu is the only one loaded up front: it sits in the header of every page
// and it talks to nothing, so it costs almost nothing. The rest speak GraphQL,
// which means the Redux store, which means 150 kB gzipped that a page has no
// business downloading before somebody asks for it.
const EAGER_ISLANDS: Record<string, Island> = {
  'auth-menu': AuthMenu as Island,
}

const API_ISLANDS: Record<string, React.LazyExoticComponent<Island>> = {
  'sign-in-button': React.lazy(() =>
    import('@widgets/SignInHere').then((m) => ({ default: m.SignInHere as unknown as Island }))
  ),
  'booking-form': React.lazy(() =>
    import('@widgets/BookingForm').then((m) => ({ default: m.BookingForm as unknown as Island }))
  ),
  'dentist-invite': React.lazy(() =>
    import('@widgets/DentistInvite').then((m) => ({ default: m.DentistInvite as unknown as Island }))
  ),
  'clinic-join': React.lazy(() =>
    import('@widgets/ClinicJoin').then((m) => ({ default: m.ClinicJoin as unknown as Island }))
  ),
  'booking-dialog': React.lazy(() =>
    import('@widgets/BookingDialog').then((m) => ({ default: m.BookingDialog as unknown as Island }))
  ),
}

// Heavy but needing no API: loaded when the page has one, without the store.
const PLAIN_ISLANDS: Record<string, React.LazyExoticComponent<Island>> = {
  'clinic-map': React.lazy(() =>
    import('@widgets/ClinicMap').then((m) => ({ default: m.ClinicMap as unknown as Island }))
  ),
}

const render = (name: string, props: Record<string, unknown>): React.ReactNode | null => {
  const Eager = EAGER_ISLANDS[name]
  if (Eager) {
    return (
      <ModalProvider>
        <Eager {...props} />
        <Modals />
      </ModalProvider>
    )
  }

  const Plain = PLAIN_ISLANDS[name]
  if (Plain) {
    return (
      <React.Suspense fallback={null}>
        <Plain {...props} />
      </React.Suspense>
    )
  }

  const Lazy = API_ISLANDS[name]
  if (Lazy) {
    return (
      <React.Suspense fallback={null}>
        <StoreProvider>
          <Lazy {...props} />
        </StoreProvider>
      </React.Suspense>
    )
  }

  return null
}

// Turbo Drive swaps the body on every visit instead of loading a new page, so
// islands mount on each `turbo:load` (the first page included) and unmount
// before Turbo caches the page: a cached snapshot is plain HTML, and a root
// left behind would point at nodes that are gone.
const roots = new Map<HTMLElement, ReactDOM.Root>()

const mount = (element: HTMLElement) => {
  if (roots.has(element)) return
  const name = element.dataset.island
  const props = element.dataset.props ? JSON.parse(element.dataset.props) : {}
  const content = name ? render(name, props) : null

  if (!content) {
    console.warn(`Unknown island: ${name}`)
    return
  }

  const root = ReactDOM.createRoot(element)
  root.render(<React.StrictMode>{content}</React.StrictMode>)
  roots.set(element, root)
}

const unmountAll = () => {
  roots.forEach((root) => root.unmount())
  roots.clear()
}

// Listeners on the document: once for the whole visit, not once per page.
enableSlotStrips()
enableTrackedLinks()
enableCalendar()

document.addEventListener('turbo:load', () => {
  document.querySelectorAll<HTMLElement>('[data-island]').forEach(mount)
  enableNearButtons()
  revealSlotStrips()
  enablePrintButtons()
})
document.addEventListener('turbo:before-cache', unmountAll)
