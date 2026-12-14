import React from 'react'
import ReactDOM from 'react-dom/client'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { AuthMenu, SignInButton } from '@widgets/AuthMenu'
import { enableNearButtons } from '@shared/lib/near'
import { enableSlotStrips } from '@shared/lib/slot-strip'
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
  'sign-in-button': SignInButton as Island,
}

const API_ISLANDS: Record<string, React.LazyExoticComponent<Island>> = {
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

const mount = (element: HTMLElement) => {
  const name = element.dataset.island
  const props = element.dataset.props ? JSON.parse(element.dataset.props) : {}
  const content = name ? render(name, props) : null

  if (!content) {
    console.warn(`Unknown island: ${name}`)
    return
  }

  ReactDOM.createRoot(element).render(<React.StrictMode>{content}</React.StrictMode>)
}

document.querySelectorAll<HTMLElement>('[data-island]').forEach(mount)
enableNearButtons()
enableSlotStrips()
enablePrintButtons()
enableTrackedLinks()
