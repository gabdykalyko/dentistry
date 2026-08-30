import React from 'react'
import { pickCopy } from '@shared/lib/i18n/copy'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

const COPY = pickCopy({
  ru: { signIn: 'Войти', register: 'Регистрация' },
  kk: { signIn: 'Кіру', register: 'Тіркелу' },
})

// Shown to visitors who are not signed in. A signed-in header is rendered by
// Rails, which already knows who you are — no JavaScript needed for that.
export const AuthMenu: React.FC = () => {
  const { openModal } = useModal()

  return (
    <div className="flex items-center gap-2">
      <Button variant="ghost" onClick={() => openModal(ModalType.Login)}>
        {COPY.signIn}
      </Button>
      <Button onClick={() => openModal(ModalType.Register)}>
        {COPY.register}
      </Button>
    </div>
  )
}
