import React from 'react'
import StoreProvider from '@app/providers/StoreProvider'
import { useModal, ModalType } from '@app/providers/ModalProvider'
import { LoginDialog } from '@widgets/LoginDialog'
import { RegisterDialog } from '@widgets/RegisterDialog'
import { PasswordResetDialog } from '@widgets/PasswordResetDialog'

// Every dialog that talks to the auth API, in one chunk, loaded the first time
// somebody opens one of them. Default export because Modals reaches it through
// React.lazy.
const AuthDialogs: React.FC = () => {
  const { isOpen, closeModal } = useModal()
  const close = (open: boolean) => !open && closeModal()

  return (
    <StoreProvider>
      <LoginDialog open={isOpen(ModalType.Login)} onOpenChange={close} />
      <RegisterDialog open={isOpen(ModalType.Register)} onOpenChange={close} />
      <PasswordResetDialog open={isOpen(ModalType.PasswordReset)} onOpenChange={close} />
    </StoreProvider>
  )
}

export default AuthDialogs
