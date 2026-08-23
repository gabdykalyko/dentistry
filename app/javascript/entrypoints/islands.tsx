import React from 'react'
import ReactDOM from 'react-dom/client'
import { Provider } from 'react-redux'
import '@app/index.css'
import { store } from '@app/store'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { AuthMenu } from '@widgets/AuthMenu'
import { BookingForm } from '@widgets/BookingForm'
import { ClinicJoin } from '@widgets/ClinicJoin'
import { DentistInvite } from '@widgets/DentistInvite'

// Public pages are HTML rendered by Rails. The few genuinely interactive bits —
// the auth dialogs, the booking form — are mounted into placeholders the server
// leaves behind, so a page still means something without JavaScript.
const ISLANDS: Record<string, React.FC<Record<string, unknown>>> = {
  'auth-menu': AuthMenu as React.FC<Record<string, unknown>>,
  'booking-form': BookingForm as unknown as React.FC<Record<string, unknown>>,
  'dentist-invite': DentistInvite as unknown as React.FC<Record<string, unknown>>,
  'clinic-join': ClinicJoin as unknown as React.FC<Record<string, unknown>>,
}

const mount = (element: HTMLElement) => {
  const name = element.dataset.island
  const Component = name ? ISLANDS[name] : undefined

  if (!Component) {
    console.warn(`Unknown island: ${name}`)
    return
  }

  const props = element.dataset.props ? JSON.parse(element.dataset.props) : {}

  ReactDOM.createRoot(element).render(
    <React.StrictMode>
      <Provider store={store}>
        <ModalProvider>
          <Component {...props} />
          <Modals />
        </ModalProvider>
      </Provider>
    </React.StrictMode>
  )
}

document.querySelectorAll<HTMLElement>('[data-island]').forEach(mount)
