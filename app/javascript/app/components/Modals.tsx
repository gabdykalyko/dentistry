import React from 'react'
import { useModal } from '@app/providers/ModalProvider'

const AuthDialogs = React.lazy(() => import('@widgets/AuthDialogs'))

// Nothing at all until somebody asks for a dialog, and everything from then on:
// once loaded the dialogs stay mounted, so closing one animates out the way it
// animated in.
export const Modals: React.FC = () => {
  const { activeModal } = useModal()
  const [everOpened, setEverOpened] = React.useState(false)

  React.useEffect(() => {
    if (activeModal) setEverOpened(true)
  }, [activeModal])

  if (!everOpened) return null

  return (
    <React.Suspense fallback={null}>
      <AuthDialogs />
    </React.Suspense>
  )
}
