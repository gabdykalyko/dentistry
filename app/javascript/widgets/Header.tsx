import React from 'react'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

export const Header: React.FC = () => {
  const { openModal } = useModal()

  return (
    <header className="bg-white shadow-sm">
      <div className="max-w-7xl mx-auto px-4 py-4 flex justify-between items-center">
        <h1 className="text-2xl font-bold text-blue-600">🦷 Dentistry</h1>
        <div className="flex gap-2">
          <Button variant="ghost" onClick={() => openModal(ModalType.Login)}>
            Войти
          </Button>
          <Button onClick={() => openModal(ModalType.Register)}>
            Регистрация
          </Button>
        </div>
      </div>
    </header>
  )
}

