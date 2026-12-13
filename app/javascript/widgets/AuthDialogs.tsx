import React from 'react'
import StoreProvider from '@app/providers/StoreProvider'
import { useModal, ModalType } from '@app/providers/ModalProvider'
import { TelegramLoginDialog } from '@widgets/TelegramLoginDialog'

// The sign-in dialog, loaded the first time somebody opens it. Default export
// because Modals reaches it through React.lazy. Beta: Telegram only.
const AuthDialogs: React.FC = () => {
  const { isOpen, closeModal } = useModal()
  const close = (open: boolean) => !open && closeModal()

  return (
    <StoreProvider>
      <TelegramLoginDialog open={isOpen(ModalType.Login)} onOpenChange={close} />
    </StoreProvider>
  )
}

export default AuthDialogs
