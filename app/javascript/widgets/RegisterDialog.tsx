import React from 'react'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@shared/ui/Dialog'

interface RegisterDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

export const RegisterDialog: React.FC<RegisterDialogProps> = ({ open, onOpenChange }) => {
  const [formData, setFormData] = React.useState({
    phone: '',
    email: '',
    password: '',
    confirmPassword: '',
    firstName: '',
    lastName: '',
  })

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    
    if (formData.password !== formData.confirmPassword) {
      alert('Пароли не совпадают')
      return
    }
    
    console.log('Register:', formData)
    // TODO: Implement registration logic
    onOpenChange(false)
  }

  const handleChange = (field: keyof typeof formData) => (
    e: React.ChangeEvent<HTMLInputElement>
  ) => {
    setFormData(prev => ({ ...prev, [field]: e.target.value }))
  }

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
          <div className="space-y-2">
            <label className="text-sm font-medium">Телефон *</label>
            <Input
              type="tel"
              placeholder="+7 999 123-45-67"
              value={formData.phone}
              onChange={handleChange('phone')}
              autoComplete="tel"
              required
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
            />
            <p className="text-xs text-gray-500">Для уведомлений и восстановления</p>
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
              />
            </div>
          </div>
          
          <div className="space-y-2">
            <label className="text-sm font-medium">Пароль *</label>
            <Input
              type="password"
              placeholder="Минимум 8 символов"
              value={formData.password}
              onChange={handleChange('password')}
              autoComplete="new-password"
              required
              minLength={8}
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
            />
          </div>

          <Button type="submit" className="w-full">
            Зарегистрироваться
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  )
}

