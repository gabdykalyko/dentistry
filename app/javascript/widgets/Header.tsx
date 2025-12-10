import React from 'react'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

export const Header: React.FC = React.memo(() => {
  const { openModal } = useModal()

  const handleLoginClick = React.useCallback(() => {
    openModal(ModalType.Login)
  }, [openModal])

  const handleRegisterClick = React.useCallback(() => {
    openModal(ModalType.Register)
  }, [openModal])

  return (
    <header className="bg-white shadow-sm">
      <div className="max-w-7xl mx-auto px-4 py-4 flex justify-between items-center">
        <h1 className="text-2xl font-bold text-blue-600">🦷 Dentistry</h1>
        <div className="flex gap-2">
          <Button variant="ghost" onClick={handleLoginClick}>
            Войти
          </Button>
          <Button onClick={handleRegisterClick}>
            Регистрация
          </Button>
        </div>
      </div>
    </header>
  )
})

