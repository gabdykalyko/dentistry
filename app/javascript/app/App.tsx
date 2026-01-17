import React from 'react'
import { Provider } from 'react-redux'
import { Header } from '@widgets/Header'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { HomePage } from '@pages/HomePage/HomePage'
import { store } from '@app/store'

const AppContent: React.FC = () => {
  return (
    <div className="min-h-screen bg-gray-50">
      <Header />
      <HomePage />
      <Modals />
    </div>
  )
}

export const App: React.FC = () => {
  return (
    <Provider store={store}>
      <ModalProvider>
        <AppContent />
      </ModalProvider>
    </Provider>
  )
}
