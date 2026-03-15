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
import { AuthErrorCode } from '@shared/api/generated/types'
import { useRegisterUserMutation } from '@shared/api/hooks'
import { getAuthErrorMessages, getAuthErrorMessage } from '@shared/lib/i18n/errors'

interface RegisterDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

export const RegisterDialog: React.FC<RegisterDialogProps> = React.memo(({ open, onOpenChange }) => {
  const [formData, setFormData] = React.useState({
    phone: '',
    email: '',
    password: '',
    confirmPassword: '',
    firstName: '',
    lastName: '',
  })
  const [error, setError] = React.useState<string | null>(null)

  const [registerUser, { isLoading }] = useRegisterUserMutation()

  const handleSubmit = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    
    if (formData.password !== formData.confirmPassword) {
      setError(getAuthErrorMessage(AuthErrorCode.PASSWORDS_MISMATCH))
      return
    }

    try {
      const result = await registerUser({
        input: {
          phone: formData.phone,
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
        })
      }
    } catch (err) {
      setError('Произошла ошибка при регистрации')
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
          <DialogTitle>Регистрация</DialogTitle>
          <DialogDescription>
            Создайте аккаунт для доступа ко всем возможностям
          </DialogDescription>
        </DialogHeader>
        
        <form onSubmit={handleSubmit} className="space-y-4">
          {error && (
            <div className="p-3 text-sm text-red-600 bg-red-50 rounded-md">
              {error}
            </div>
          )}

          <div className="space-y-2">
            <label className="text-sm font-medium">Телефон *</label>
            <PhoneInput
              value={formData.phone}
              onChange={(value) => setFormData(prev => ({ ...prev, phone: value }))}
              autoComplete="tel"
              required
              disabled={isLoading}
            />
            <p className="text-xs text-gray-500">Используется для входа</p>
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium">Email *</label>
            <Input
              type="email"
              placeholder="your@email.com"
              value={formData.email}
              onChange={handleChange('email')}
              autoComplete="email"
              required
              disabled={isLoading}
            />
            <p className="text-xs text-gray-500">Для уведомлений и восстановления пароля</p>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium">Имя *</label>
              <Input
                type="text"
                placeholder="Иван"
                value={formData.firstName}
                onChange={handleChange('firstName')}
                autoComplete="given-name"
                required
                disabled={isLoading}
              />
            </div>
            
            <div className="space-y-2">
              <label className="text-sm font-medium">Фамилия</label>
              <Input
                type="text"
                placeholder="Иванов"
                value={formData.lastName}
                onChange={handleChange('lastName')}
                autoComplete="family-name"
                disabled={isLoading}
              />
            </div>
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium">Пароль *</label>
            <Input
              type="password"
              placeholder="Минимум 6 символов"
              value={formData.password}
              onChange={handleChange('password')}
              autoComplete="new-password"
              required
              minLength={6}
              disabled={isLoading}
            />
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium">Повторите пароль *</label>
            <Input
              type="password"
              placeholder="Повторите пароль"
              value={formData.confirmPassword}
              onChange={handleChange('confirmPassword')}
              autoComplete="new-password"
              required
              disabled={isLoading}
            />
          </div>

          <Button type="submit" className="w-full" disabled={isLoading}>
            {isLoading ? 'Регистрация...' : 'Зарегистрироваться'}
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  )
})

RegisterDialog.displayName = 'RegisterDialog'
