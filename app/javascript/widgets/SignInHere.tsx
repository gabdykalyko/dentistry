import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'

// «Мои записи», the cabinet and the other pages that ask to sign in: the way in
// is on the page itself, one tap, and signing in reloads it. (The header's
// «Войти» opens the dialog instead.)
export const SignInHere: React.FC = () => (
  <div className="max-w-sm space-y-3">
    <TelegramLoginButton onSignedIn={() => window.location.reload()} />
    <LegalNote />
  </div>
)
