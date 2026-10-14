import React, { useCallback } from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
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
import { useRegisterUserMutation, useRequestPhoneVerificationMutation } from '@shared/api/hooks'
import { getAuthErrorMessages, getAuthErrorMessage, getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, channelName } from '@shared/lib/i18n/copy'

interface RegisterDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

const COPY = pickCopy({
  ru: {
    title: 'Регистрация',
    description: 'Создайте аккаунт для доступа ко всем возможностям',
    phone: 'Телефон *',
    phoneHint: 'Используется для входа',
    email: 'Email',
    emailHint: 'Необязательно. Вход и восстановление доступа — по телефону.',
    firstName: 'Имя *',
    firstNamePlaceholder: 'Иван',
    lastName: 'Фамилия',
    lastNamePlaceholder: 'Иванов',
    password: 'Пароль *',
    passwordPlaceholder: 'Минимум 6 символов',
    confirmation: 'Повторите пароль *',
    confirmationPlaceholder: 'Повторите пароль',
    submit: 'Зарегистрироваться',
    submitting: 'Регистрация…',
    failed: 'Произошла ошибка при регистрации',
    code: `Код из ${channelName()} *`,
    getCode: 'Получить код',
    resendCode: 'Отправить снова',
    sending: 'Отправка…',
    codeHint: 'Подтвердите номер: мы отправим на него одноразовый код.',
    failedCode: 'Не удалось отправить код',
  },
  kk: {
    title: 'Тіркелу',
    description: 'Барлық мүмкіндіктерге қол жеткізу үшін аккаунт жасаңыз',
    phone: 'Телефон *',
    phoneHint: 'Кіру үшін пайдаланылады',
    email: 'Email',
    emailHint: 'Міндетті емес. Кіру және қалпына келтіру — телефон арқылы.',
    firstName: 'Аты *',
    firstNamePlaceholder: 'Айдос',
    lastName: 'Тегі',
    lastNamePlaceholder: 'Сериков',
    password: 'Құпия сөз *',
    passwordPlaceholder: 'Кемінде 6 таңба',
    confirmation: 'Құпия сөзді қайталаңыз *',
    confirmationPlaceholder: 'Құпия сөзді қайталаңыз',
    submit: 'Тіркелу',
    submitting: 'Тіркелуде…',
    failed: 'Тіркелу кезінде қате шықты',
    code: `${channelName()} коды *`,
    getCode: 'Кодты алу',
    resendCode: 'Қайта жіберу',
    sending: 'Жіберілуде…',
    codeHint: 'Нөмірді растаңыз: оған біржолғы код жібереміз.',
    failedCode: 'Кодты жіберу мүмкін болмады',
  },
})

export const RegisterDialog: React.FC<RegisterDialogProps> = React.memo(({ open, onOpenChange }) => {
  // One prefix per mounted dialog, so a label points at its own input even if
  // the dialog is ever rendered twice on a page.
  const field = React.useId()
  const [formData, setFormData] = React.useState({
    phone: '',
    email: '',
    password: '',
    confirmPassword: '',
    firstName: '',
    lastName: '',
    code: '',
  })
  const [codeSent, setCodeSent] = React.useState(false)
  const [error, setError] = React.useState<string | null>(null)

  const [registerUser, { isLoading }] = useRegisterUserMutation()
  const [requestCode, { isLoading: isSendingCode }] = useRequestPhoneVerificationMutation()

  // Registration proves the phone the same way booking does: an account is
  // worth nothing to a clinic if nobody answers the number on it.
  const handleRequestCode = useCallback(async () => {
    setError(null)

    try {
      const result = await requestCode({ input: { phone: formData.phone } }).unwrap()

      if (result.requestPhoneVerification?.errors?.length) {
        setError(getMutationErrorMessages(result.requestPhoneVerification.errors))
        return
      }

      setCodeSent(true)
    } catch (err) {
      setError(COPY.failedCode)
      console.error('Code request error:', err)
    }
  }, [formData.phone, requestCode])

  const handleSubmit = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    
    if (formData.password !== formData.confirmPassword) {
      setError(getAuthErrorMessage('PASSWORDS_MISMATCH'))
      return
    }

    try {
      const result = await registerUser({
        input: {
          phone: formData.phone,
          code: formData.code,
          email: formData.email,
          password: formData.password,
          passwordConfirmation: formData.confirmPassword,
          firstName: formData.firstName,
          lastName: formData.lastName || undefined,
        }
      }).unwrap()

      if (result.registerUser?.errors && result.registerUser.errors.length > 0) {
        setError(getAuthErrorMessages(result.registerUser.errors))
        return
      }

      if (result.registerUser?.user) {
        onOpenChange(false)
        setFormData({
          phone: '',
          email: '',
          password: '',
          confirmPassword: '',
          firstName: '',
          lastName: '',
          code: '',
        })
        setCodeSent(false)
      }
    } catch (err) {
      setError(COPY.failed)
      console.error('Registration error:', err)
    }
  }, [formData, registerUser, onOpenChange])

  const handleChange = useCallback((field: keyof typeof formData) => (
    e: React.ChangeEvent<HTMLInputElement>
  ) => {
    setFormData(prev => ({ ...prev, [field]: e.target.value }))
  }, [])

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md max-h-[90vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle>{COPY.title}</DialogTitle>
          <DialogDescription>
            {COPY.description}
          </DialogDescription>
        </DialogHeader>
        
        <form onSubmit={handleSubmit} className="space-y-4">
          {error && (
            <div className="p-3 text-sm text-danger bg-danger-tint rounded-md">
              {error}
            </div>
          )}

          <div className="space-y-2">
            <label className="text-sm font-medium" htmlFor={`${field}-phone`}>{COPY.phone}</label>
            <PhoneInput
              id={`${field}-phone`}
              value={formData.phone}
              onChange={(value) => setFormData(prev => ({ ...prev, phone: value }))}
              autoComplete="tel"
              required
              disabled={isLoading}
            />
            <p className="text-xs text-ink-faint">{COPY.phoneHint}</p>
          </div>

          <div className="space-y-2 rounded-lg border border-line p-3">
            <p className="text-xs text-ink-faint">{COPY.codeHint}</p>
            <div className="flex items-end gap-3">
              <Button
                type="button"
                variant="outline"
                onClick={handleRequestCode}
                disabled={isSendingCode || !formData.phone}
              >
                {isSendingCode ? COPY.sending : codeSent ? COPY.resendCode : COPY.getCode}
              </Button>

              {codeSent && (
                <div className="flex-1 space-y-2">
                  <label className="text-sm font-medium" htmlFor={`${field}-code`}>{COPY.code}</label>
                  <Input
                    id={`${field}-code`}
                    inputMode="numeric"
                    placeholder="123456"
                    value={formData.code}
                    onChange={handleChange('code')}
                    autoComplete="one-time-code"
                    required
                    disabled={isLoading}
                  />
                </div>
              )}
            </div>
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium" htmlFor={`${field}-email`}>{COPY.email}</label>
            <Input
              id={`${field}-email`}
              type="email"
              placeholder="your@email.com"
              value={formData.email}
              onChange={handleChange('email')}
              autoComplete="email"
              disabled={isLoading}
            />
            <p className="text-xs text-ink-faint">{COPY.emailHint}</p>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium" htmlFor={`${field}-first-name`}>{COPY.firstName}</label>
              <Input
                type="text"
                placeholder={COPY.firstNamePlaceholder}
                id={`${field}-first-name`}
                value={formData.firstName}
                onChange={handleChange('firstName')}
                autoComplete="given-name"
                required
                disabled={isLoading}
              />
            </div>
            
            <div className="space-y-2">
              <label className="text-sm font-medium" htmlFor={`${field}-last-name`}>{COPY.lastName}</label>
              <Input
                type="text"
                placeholder={COPY.lastNamePlaceholder}
                id={`${field}-last-name`}
                value={formData.lastName}
                onChange={handleChange('lastName')}
                autoComplete="family-name"
                disabled={isLoading}
              />
            </div>
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium" htmlFor={`${field}-password`}>{COPY.password}</label>
            <Input
              type="password"
              placeholder={COPY.passwordPlaceholder}
              id={`${field}-password`}
                value={formData.password}
              onChange={handleChange('password')}
              autoComplete="new-password"
              required
              minLength={6}
              disabled={isLoading}
            />
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium" htmlFor={`${field}-confirm-password`}>{COPY.confirmation}</label>
            <Input
              type="password"
              placeholder={COPY.confirmationPlaceholder}
              id={`${field}-confirm-password`}
                value={formData.confirmPassword}
              onChange={handleChange('confirmPassword')}
              autoComplete="new-password"
              required
              disabled={isLoading}
            />
          </div>

          <Button type="submit" className="w-full" disabled={isLoading || !codeSent}>
            {isLoading ? COPY.submitting : COPY.submit}
          </Button>
          <LegalNote />
        </form>
      </DialogContent>
    </Dialog>
  )
})

RegisterDialog.displayName = 'RegisterDialog'
