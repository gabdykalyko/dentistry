import React from 'react'
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@shared/ui/Dialog'
import { LegalNote } from '@shared/ui/LegalNote'
import { pickCopy } from '@shared/lib/i18n/copy'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'

const COPY = pickCopy({
  ru: {
    title: 'Вход',
    description: 'Входите и регистрируйтесь через Telegram — без паролей и кодов. Впервые здесь? Аккаунт создастся сам.',
  },
  kk: {
    title: 'Кіру',
    description: 'Telegram арқылы кіріңіз және тіркеліңіз — құпиясөзсіз және кодсыз. Алғаш рет пе? Аккаунт өзі ашылады.',
  },
})

interface Props {
  open: boolean
  onOpenChange: (open: boolean) => void
}

// Signing in and signing up are the same thing now: the bot confirms, and a
// first-timer gets an account. The header is Rails-rendered, so a reload shows
// who is signed in.
export const TelegramLoginDialog: React.FC<Props> = ({ open, onOpenChange }) => (
  <Dialog open={open} onOpenChange={onOpenChange}>
    <DialogContent className="sm:max-w-md">
      <DialogHeader>
        <DialogTitle>{COPY.title}</DialogTitle>
        <DialogDescription>{COPY.description}</DialogDescription>
      </DialogHeader>
      <TelegramLoginButton onSignedIn={() => window.location.reload()} />
      <LegalNote />
    </DialogContent>
  </Dialog>
)
