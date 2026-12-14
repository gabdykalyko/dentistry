import React from 'react'
import { pickCopy } from '@shared/lib/i18n/copy'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

const COPY = pickCopy({
  ru: { signIn: 'Войти' },
  kk: { signIn: 'Кіру' },
})

// Shown to visitors who are not signed in. A signed-in header is rendered by
// Rails, which already knows who you are — no JavaScript needed for that.
// One button: signing in through Telegram also signs a newcomer up.
export const AuthMenu: React.FC = () => {
  const { openModal } = useModal()

  return (
    <Button variant="outline" onClick={() => openModal(ModalType.Login)}>
      {COPY.signIn}
    </Button>
  )
}

// "Мои записи" and anywhere else a page asks to sign in: the same dialog.
export const SignInButton: React.FC = () => {
  const { openModal } = useModal()

  return (
    <Button onClick={() => openModal(ModalType.Login)}>
      {pickCopy({ ru: 'Войти через Telegram', kk: 'Telegram арқылы кіру' })}
    </Button>
  )
}
