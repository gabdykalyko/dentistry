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
  useLoginUserMutation,
  useLoginWithPhoneCodeMutation,
  useRequestPhoneVerificationMutation,
} from '@shared/api/hooks'
import { getAuthErrorMessages, getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, channelName } from '@shared/lib/i18n/copy'
import { useModal, ModalType } from '@app/providers/ModalProvider'

interface LoginDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

const COPY = pickCopy({
  ru: {
    title: 'Вход',
    byCode: `Войдём по коду из ${channelName()} — пароль не нужен`,
    byPassword: 'Введите телефон и пароль',
    phone: 'Телефон',
    code: `Код из ${channelName()}`,
    password: 'Пароль',
    passwordPlaceholder: 'Введите пароль',
    getCode: 'Получить код',
    sending: 'Отправляем…',
    signIn: 'Войти',
    signingIn: 'Входим…',
    changePhone: 'Изменить номер',
    usePassword: 'Войти по паролю',
    useCode: `Войти по коду из ${channelName()}`,
    forgot: 'Забыли пароль?',
    failedCode: 'Не удалось отправить код',
    failedLogin: 'Произошла ошибка при входе',
  },
  kk: {
    title: 'Кіру',
    byCode: `${channelName()} кодымен кіреміз — құпия сөз қажет емес`,
    byPassword: 'Телефон мен құпия сөзді енгізіңіз',
    phone: 'Телефон',
    code: `${channelName()} коды`,
    password: 'Құпия сөз',
    passwordPlaceholder: 'Құпия сөзді енгізіңіз',
    getCode: 'Кодты алу',
    sending: 'Жіберілуде…',
    signIn: 'Кіру',
    signingIn: 'Кіруде…',
    changePhone: 'Нөмірді өзгерту',
    usePassword: 'Құпия сөзбен кіру',
    useCode: `${channelName()} кодымен кіру`,
    forgot: 'Құпия сөзді ұмыттыңыз ба?',
    failedCode: 'Кодты жіберу мүмкін болмады',
    failedLogin: 'Кіру кезінде қате шықты',
  },
})

// Two ways in, and the code is the default. A patient who booked without ever
// registering has no password to type — the phone is their account — and that
// is now most of the people who open this. The password stays for dentists and
// clinic staff, who sign in often and would not thank us for a text each time.
export const LoginDialog: React.FC<LoginDialogProps> = React.memo(({ open, onOpenChange }) => {
  const [mode, setMode] = React.useState<'code' | 'password'>('code')
  // One prefix per mounted dialog, so a label points at its own input.
  const field = React.useId()
  const [codeSent, setCodeSent] = React.useState(false)
  const [phone, setPhone] = React.useState('')
  const [code, setCode] = React.useState('')
  const [password, setPassword] = React.useState('')
  const [error, setError] = React.useState<string | null>(null)

  const [loginUser, { isLoading: isLoggingIn }] = useLoginUserMutation()
  const [loginWithCode, { isLoading: isLoggingInWithCode }] = useLoginWithPhoneCodeMutation()
  const [requestCode, { isLoading: isSending }] = useRequestPhoneVerificationMutation()
  const { openModal } = useModal()

  const switchMode = useCallback((next: 'code' | 'password') => {
    setMode(next)
    setCodeSent(false)
    setCode('')
    setPassword('')
    setError(null)
  }, [])

  const handlePassword = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)

    try {
      const result = await loginUser({ input: { phone, password } }).unwrap()

      if (result.loginUser?.errors?.length) {
        setError(getAuthErrorMessages(result.loginUser.errors))
        return
      }

      if (result.loginUser?.user) window.location.reload()
    } catch (err) {
      setError(COPY.failedLogin)
      console.error('Login error:', err)
    }
  }, [phone, password, loginUser])

  const handleRequestCode = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)

    try {
      const result = await requestCode({ input: { phone } }).unwrap()

      if (result.requestPhoneVerification?.errors?.length) {
        setError(getMutationErrorMessages(result.requestPhoneVerification.errors))
        return
      }

      setCodeSent(true)
    } catch (err) {
      setError(COPY.failedCode)
      console.error('Code request error:', err)
    }
  }, [phone, requestCode])

  const handleCode = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)

    try {
      const result = await loginWithCode({ input: { phone, code } }).unwrap()

      if (result.loginWithPhoneCode?.errors?.length) {
        setError(getAuthErrorMessages(result.loginWithPhoneCode.errors))
        return
      }

      if (result.loginWithPhoneCode?.user) window.location.reload()
    } catch (err) {
      setError(COPY.failedLogin)
      console.error('Code login error:', err)
    }
  }, [phone, code, loginWithCode])

  const submit = mode === 'password' ? handlePassword : codeSent ? handleCode : handleRequestCode

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>{COPY.title}</DialogTitle>
          <DialogDescription>
            {mode === 'password' ? COPY.byPassword : COPY.byCode}
          </DialogDescription>
        </DialogHeader>

        <form onSubmit={submit} className="space-y-4">
          {error && (
            <div className="rounded-md bg-danger-tint p-3 text-sm text-danger">{error}</div>
          )}

          <div className="space-y-2">
            <label className="text-sm font-medium" htmlFor={`${field}-phone`}>{COPY.phone}</label>
            <PhoneInput
              id={`${field}-phone`}
              value={phone}
              onChange={setPhone}
              autoComplete="tel"
              required
              disabled={isSending || isLoggingIn || isLoggingInWithCode || codeSent}
            />
          </div>

          {mode === 'password' && (
            <div className="space-y-2">
              <label className="text-sm font-medium" htmlFor={`${field}-password`}>{COPY.password}</label>
              <Input
                type="password"
                placeholder={COPY.passwordPlaceholder}
                id={`${field}-password`}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                autoComplete="current-password"
                required
                disabled={isLoggingIn}
              />
            </div>
          )}

          {mode === 'code' && codeSent && (
            <div className="space-y-2">
              <label className="text-sm font-medium" htmlFor={`${field}-code`}>{COPY.code}</label>
              <Input
                inputMode="numeric"
                placeholder="123456"
                id={`${field}-code`}
                value={code}
                onChange={(e) => setCode(e.target.value)}
                autoComplete="one-time-code"
                required
                disabled={isLoggingInWithCode}
              />
            </div>
          )}

          <Button
            type="submit"
            className="w-full"
            disabled={isSending || isLoggingIn || isLoggingInWithCode}
          >
            {mode === 'password'
              ? (isLoggingIn ? COPY.signingIn : COPY.signIn)
              : codeSent
                ? (isLoggingInWithCode ? COPY.signingIn : COPY.signIn)
                : (isSending ? COPY.sending : COPY.getCode)}
          </Button>

          <div className="flex items-center justify-between gap-4 text-sm">
            {mode === 'code' && codeSent ? (
              <button
                type="button"
                className="text-muted-foreground hover:underline"
                onClick={() => switchMode('code')}
              >
                {COPY.changePhone}
              </button>
            ) : (
              <button
                type="button"
                className="text-primary hover:underline"
                onClick={() => switchMode(mode === 'code' ? 'password' : 'code')}
              >
                {mode === 'code' ? COPY.usePassword : COPY.useCode}
              </button>
            )}

            {mode === 'password' && (
              <button
                type="button"
                className="text-muted-foreground hover:underline"
                onClick={() => openModal(ModalType.PasswordReset)}
              >
                {COPY.forgot}
              </button>
            )}
          </div>
        </form>
      </DialogContent>
    </Dialog>
  )
})

LoginDialog.displayName = 'LoginDialog'
