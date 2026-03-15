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
import { useLoginUserMutation } from '@shared/api/generated/types'
import { getAuthErrorMessages } from '@shared/lib/i18n/errors'

interface LoginDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

export const LoginDialog: React.FC<LoginDialogProps> = React.memo(({ open, onOpenChange }) => {
  const [phone, setPhone] = React.useState('')
  const [password, setPassword] = React.useState('')
  const [error, setError] = React.useState<string | null>(null)

  const [loginUser, { isLoading }] = useLoginUserMutation()

  const handleSubmit = useCallback(async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)

    try {
      const result = await loginUser({
        input: { phone, password }
      }).unwrap()

      if (result.loginUser?.errors && result.loginUser.errors.length > 0) {
        setError(getAuthErrorMessages(result.loginUser.errors))
        return
      }

      if (result.loginUser?.user) {
        onOpenChange(false)
        setPhone('')
        setPassword('')
        window.location.reload()
      }
    } catch (err) {
      setError('Произошла ошибка при входе')
      console.error('Login error:', err)
    }
  }, [phone, password, loginUser, onOpenChange])

  const handlePhoneChange = useCallback((value: string) => {
    setPhone(value)
  }, [])

  const handlePasswordChange = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setPassword(e.target.value)
  }, [])

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Вход</DialogTitle>
          <DialogDescription>
            Войдите в свой аккаунт используя телефон
          </DialogDescription>
        </DialogHeader>
        
        <form onSubmit={handleSubmit} className="space-y-4">
          {error && (
            <div className="p-3 text-sm text-red-600 bg-red-50 rounded-md">
              {error}
            </div>
          )}

          <div className="space-y-2">
            <label className="text-sm font-medium">Телефон</label>
            <PhoneInput
              value={phone}
              onChange={handlePhoneChange}
              autoComplete="tel"
              required
              disabled={isLoading}
            />
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium">Пароль</label>
            <Input
              type="password"
              placeholder="Введите пароль"
              value={password}
              onChange={handlePasswordChange}
              autoComplete="current-password"
              required
              disabled={isLoading}
            />
          </div>

          <div className="flex justify-end">
            <button
              type="button"
              className="text-sm text-blue-600 hover:underline"
            >
              Забыли пароль?
            </button>
          </div>

          <Button type="submit" className="w-full" disabled={isLoading}>
            {isLoading ? 'Вход...' : 'Войти'}
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  )
})

LoginDialog.displayName = 'LoginDialog'
