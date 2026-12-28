import React from 'react'
import { localePath, pickCopy } from '@shared/lib/i18n/copy'
import { SIGNED_IN_EVENT } from '@shared/lib/signed-in'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

const COPY = pickCopy({
  ru: { signIn: 'Войти', account: 'Кабинет' },
  kk: { signIn: 'Кіру', account: 'Кабинет' },
})

// Shown to visitors who are not signed in. A signed-in header is rendered by
// Rails, which already knows who you are — no JavaScript needed for that.
// One button: signing in through Telegram also signs a newcomer up.
export const AuthMenu: React.FC = () => {
  const { openModal } = useModal()
  // Signing in inside the booking form does not reload the page: the header
  // has to stop offering «Войти» all the same.
  const [signedIn, setSignedIn] = React.useState(false)

  React.useEffect(() => {
    const onSignedIn = () => setSignedIn(true)
    window.addEventListener(SIGNED_IN_EVENT, onSignedIn)
    return () => window.removeEventListener(SIGNED_IN_EVENT, onSignedIn)
  }, [])

  if (signedIn) {
    return (
      <a href={localePath('/account')} className="inline-flex min-h-10 items-center text-sm font-medium text-ink-soft transition hover:text-ink">
        {COPY.account}
      </a>
    )
  }

  return (
    <Button variant="outline" onClick={() => openModal(ModalType.Login)}>
      {COPY.signIn}
    </Button>
  )
}
