import React from 'react'

export enum ModalType {
  Login = 'login',
  Register = 'register',
  PasswordReset = 'password-reset',
}

interface ModalContextType {
  activeModal: ModalType | null
  openModal: (modal: ModalType) => void
  closeModal: () => void
  isOpen: (modal: ModalType) => boolean
}

const ModalContext = React.createContext<ModalContextType | undefined>(undefined)

export const ModalProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [activeModal, setActiveModal] = React.useState<ModalType | null>(null)

  const value = React.useMemo(
    () => ({
      activeModal,
      openModal: (modal: ModalType) => setActiveModal(modal),
      closeModal: () => setActiveModal(null),
      isOpen: (modal: ModalType) => activeModal === modal,
    }),
    [activeModal]
  )

  return <ModalContext.Provider value={value}>{children}</ModalContext.Provider>
}

export const useModal = () => {
  const context = React.useContext(ModalContext)
  if (!context) {
    throw new Error('useModal must be used within ModalProvider')
  }
  return context
}
