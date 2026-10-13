import React, { useCallback } from 'react'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { PhoneInput } from '@shared/ui/PhoneInput'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@shared/ui/Dialog'
import {
  useRequestPhoneVerificationMutation,
  useResetPasswordMutation,
} from '@shared/api/hooks'
import { getAuthErrorMessages, getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, channelName } from '@shared/lib/i18n/copy'

interface PasswordResetDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

const COPY = pickCopy({
  ru: {
    title: 'Восстановление пароля',
    stepPhone: 'Мы отправим код подтверждения на ваш номер',
    stepCode: `Введите код из ${channelName()} и новый пароль`,
    phone: 'Телефон',
    code: `Код из ${channelName()}`,
    password: 'Новый пароль',
    passwordPlaceholder: 'Минимум 6 символов',
    confirmation: 'Повторите пароль',
    confirmationPlaceholder: 'Ещё раз',
    getCode: 'Получить код',
    sending: 'Отправляем…',
    save: 'Изменить пароль',
    saving: 'Сохраняем…',
    changePhone: 'Изменить номер',
    failedCode: 'Не удалось отправить код',
    failedReset: 'Не удалось изменить пароль',
  },
  kk: {
    title: 'Құпия сөзді қалпына келтіру',
    stepPhone: 'Нөміріңізге растау кодын жібереміз',
    stepCode: `${channelName()} кодын және жаңа құпия сөзді енгізіңіз`,
    phone: 'Телефон',
    code: `${channelName()} коды`,
    password: 'Жаңа құпия сөз',
    passwordPlaceholder: 'Кемінде 6 таңба',
    confirmation: 'Құпия сөзді қайталаңыз',
    confirmationPlaceholder: 'Тағы бір рет',
    getCode: 'Кодты алу',
    sending: 'Жіберілуде…',
    save: 'Құпия сөзді өзгерту',
    saving: 'Сақталуда…',
    changePhone: 'Нөмірді өзгерту',
    failedCode: 'Кодты жіберу мүмкін болмады',
    failedReset: 'Құпия сөзді өзгерту мүмкін болмады',
  },
})

// Resetting a password by phone, in the two steps the server expects: ask for a
// code, then send it back with the new password. There is no email flow behind
// this — people sign in with a phone here, and half of them never gave us an
// address.
export const PasswordResetDialog: React.FC<PasswordResetDialogProps> = React.memo(
  ({ open, onOpenChange }) => {
    // One prefix per mounted dialog, so a label points at its own input.
    const field = React.useId()
    const [codeSent, setCodeSent] = React.useState(false)
    const [phone, setPhone] = React.useState('')
    const [code, setCode] = React.useState('')
    const [password, setPassword] = React.useState('')
    const [passwordConfirmation, setPasswordConfirmation] = React.useState('')
    const [error, setError] = React.useState<string | null>(null)

    const [requestCode, { isLoading: isSending }] = useRequestPhoneVerificationMutation()
    const [resetPassword, { isLoading: isResetting }] = useResetPasswordMutation()

    const reset = useCallback(() => {
      setCodeSent(false)
      setPhone('')
      setCode('')
      setPassword('')
      setPasswordConfirmation('')
      setError(null)
    }, [])

    const handleClose = useCallback(
      (next: boolean) => {
        if (!next) reset()
        onOpenChange(next)
      },
      [onOpenChange, reset]
    )

    const handleRequestCode = useCallback(
      async (e: React.FormEvent) => {
        e.preventDefault()
        setError(null)

        try {
          const result = await requestCode({ input: { phone } }).unwrap()
          const errors = result.requestPhoneVerification?.errors

          if (errors && errors.length > 0) {
            setError(getMutationErrorMessages(errors))
            return
          }

          setCodeSent(true)
        } catch (err) {
          setError(COPY.failedCode)
          console.error('Password reset code error:', err)
        }
      },
      [phone, requestCode]
    )

    const handleReset = useCallback(
      async (e: React.FormEvent) => {
        e.preventDefault()
        setError(null)

        try {
          const result = await resetPassword({
            input: { phone, code, password, passwordConfirmation },
          }).unwrap()
          const errors = result.resetPassword?.errors

          if (errors && errors.length > 0) {
            setError(getAuthErrorMessages(errors))
            return
          }

          if (result.resetPassword?.user) {
            // The server signs the person in on a successful reset, so the page
            // is reloaded to pick up the header Rails renders for a known user.
            window.location.reload()
          }
        } catch (err) {
          setError(COPY.failedReset)
          console.error('Password reset error:', err)
        }
      },
      [phone, code, password, passwordConfirmation, resetPassword]
    )

    return (
      <Dialog open={open} onOpenChange={handleClose}>
        <DialogContent className="sm:max-w-md">
          <DialogHeader>
            <DialogTitle>{COPY.title}</DialogTitle>
            <DialogDescription>
              {codeSent ? COPY.stepCode : COPY.stepPhone}
            </DialogDescription>
          </DialogHeader>

          <form onSubmit={codeSent ? handleReset : handleRequestCode} className="space-y-4">
            {error && (
              <div className="p-3 text-sm text-red-600 bg-red-50 rounded-md">{error}</div>
            )}

            <div className="space-y-2">
              <label className="text-sm font-medium" htmlFor={`${field}-phone`}>{COPY.phone}</label>
              <PhoneInput
                id={`${field}-phone`}
                value={phone}
                onChange={setPhone}
                autoComplete="tel"
                required
                disabled={isSending || isResetting || codeSent}
              />
            </div>

            {codeSent && (
              <>
                <div className="space-y-2">
                  <label className="text-sm font-medium" htmlFor={`${field}-code`}>{COPY.code}</label>
                  <Input
                    id={`${field}-code`}
                    inputMode="numeric"
                    placeholder="123456"
                    value={code}
                    onChange={(e) => setCode(e.target.value)}
                    autoComplete="one-time-code"
                    required
                    disabled={isResetting}
                  />
                </div>

                <div className="space-y-2">
                  <label className="text-sm font-medium" htmlFor={`${field}-password`}>{COPY.password}</label>
                  <Input
                    id={`${field}-password`}
                    type="password"
                    placeholder={COPY.passwordPlaceholder}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    autoComplete="new-password"
                    required
                    disabled={isResetting}
                  />
                </div>

                <div className="space-y-2">
                  <label className="text-sm font-medium" htmlFor={`${field}-confirmation`}>{COPY.confirmation}</label>
                  <Input
                    id={`${field}-confirmation`}
                    type="password"
                    placeholder={COPY.confirmationPlaceholder}
                    value={passwordConfirmation}
                    onChange={(e) => setPasswordConfirmation(e.target.value)}
                    autoComplete="new-password"
                    required
                    disabled={isResetting}
                  />
                </div>
              </>
            )}

            <Button type="submit" className="w-full" disabled={isSending || isResetting}>
              {codeSent
                ? (isResetting ? COPY.saving : COPY.save)
                : (isSending ? COPY.sending : COPY.getCode)}
            </Button>

            {codeSent && (
              <button
                type="button"
                className="w-full text-sm text-blue-600 hover:underline"
                onClick={reset}
                disabled={isResetting}
              >
                {COPY.changePhone}
              </button>
            )}
          </form>
        </DialogContent>
      </Dialog>
    )
  }
)

PasswordResetDialog.displayName = 'PasswordResetDialog'
