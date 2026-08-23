import React from 'react'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

// Shown to visitors who are not signed in. A signed-in header is rendered by
// Rails, which already knows who you are — no JavaScript needed for that.
export const AuthMenu: React.FC = () => {
  const { openModal } = useModal()

  return (
    <div className="flex items-center gap-2">
      <Button variant="ghost" onClick={() => openModal(ModalType.Login)}>
        Войти
      </Button>
      <Button onClick={() => openModal(ModalType.Register)}>
        Регистрация
      </Button>
    </div>
  )
}
