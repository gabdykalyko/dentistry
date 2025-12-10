import React from 'react'
import { useModal, ModalType } from '@app/providers/ModalProvider'
import { LoginDialog } from '@widgets/LoginDialog'
import { RegisterDialog } from '@widgets/RegisterDialog'

export const Modals: React.FC = () => {
  const { isOpen, closeModal } = useModal()

  return (
    <>
      <LoginDialog 
        open={isOpen(ModalType.Login)} 
        onOpenChange={(open) => !open && closeModal()} 
      />
      <RegisterDialog 
        open={isOpen(ModalType.Register)} 
        onOpenChange={(open) => !open && closeModal()} 
      />
    </>
  )
}

