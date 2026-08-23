import React, { useCallback } from 'react'
import { useGetCurrentUserQuery, useLogoutUserMutation } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { useModal, ModalType } from '@app/providers/ModalProvider'

export const Header: React.FC = React.memo(() => {
  const { openModal } = useModal()
  const { data, isLoading } = useGetCurrentUserQuery()
  const [logoutUser] = useLogoutUserMutation()

  const currentUser = data?.currentUser

  const handleLoginClick = useCallback(() => {
    openModal(ModalType.Login)
  }, [openModal])

  const handleRegisterClick = useCallback(() => {
    openModal(ModalType.Register)
  }, [openModal])

  const handleLogoutClick = useCallback(async () => {
    try {
      await logoutUser({}).unwrap()
    } catch (err) {
      console.error('Logout error:', err)
    }
  }, [logoutUser])

  return (
    <header className="bg-white shadow-xs">
      <div className="max-w-7xl mx-auto px-4 py-4 flex justify-between items-center gap-6">
        <div className="flex items-center gap-8">
          <button
            type="button"
            onClick={() => window.location.assign('/')}
            className="text-2xl font-bold text-blue-600"
          >
            Dentistry
          </button>
          <nav className="hidden md:flex items-center gap-2">
            <Button variant="ghost" onClick={() => window.location.assign('/dentists')}>
              Врачи
            </Button>
            <Button variant="ghost" onClick={() => window.location.assign('/clinics')}>
              Клиники
            </Button>
            <Button variant="ghost" onClick={() => window.location.assign('/procedures')}>
              Процедуры
            </Button>
          </nav>
        </div>
        
        {isLoading ? (
          <div className="text-gray-400">Загрузка...</div>
        ) : currentUser ? (
          <div className="flex items-center gap-4">
            <span className="text-gray-700">
              Привет, <strong>{currentUser.firstName}</strong>
            </span>
            <Button variant="ghost" onClick={() => window.location.assign('/account')}>
              Кабинет
            </Button>
            {currentUser.role === 'admin' || currentUser.role === 'moderator' ? (
              <Button variant="ghost" onClick={() => window.location.assign('/admin/moderation')}>
                Модерация
              </Button>
            ) : null}
            <Button variant="ghost" onClick={handleLogoutClick}>
              Выйти
            </Button>
          </div>
        ) : (
          <div className="flex gap-2">
            <Button variant="ghost" onClick={handleLoginClick}>
              Войти
            </Button>
            <Button onClick={handleRegisterClick}>
              Регистрация
            </Button>
          </div>
        )}
      </div>
    </header>
  )
})

Header.displayName = 'Header'
