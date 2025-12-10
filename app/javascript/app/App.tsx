import React from 'react'
import { Button } from '@shared/ui/Button'
import { Header } from '@widgets/Header'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'

const AppContent: React.FC = () => {
  return (
    <div className="min-h-screen bg-gray-50">
      <Header />

      {/* Hero Section */}
      <main className="max-w-7xl mx-auto px-4 py-16">
        <div className="text-center">
          <h2 className="text-4xl font-bold text-gray-900 mb-4">
            Найдите стоматолога рядом с вами
          </h2>
          <p className="text-xl text-gray-600 mb-8">
            Лучшие врачи и клиники в вашем городе
          </p>
          
          {/* Search */}
          <div className="max-w-2xl mx-auto">
            <input
              type="text"
              placeholder="Город, специализация или имя врача..."
              className="w-full px-6 py-4 text-lg border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
            />
            <Button className="mt-4" size="lg">
              Найти врача
            </Button>
          </div>
        </div>

        {/* CTA for professionals */}
        <div className="mt-24 bg-white rounded-lg shadow-md p-8">
          <h3 className="text-2xl font-bold text-center mb-6">
            Для врачей и клиник
          </h3>
          <div className="flex gap-4 justify-center">
            <Button variant="outline" size="lg">
              Создать профиль врача
            </Button>
            <Button variant="outline" size="lg">
              Зарегистрировать клинику
            </Button>
          </div>
        </div>
      </main>

      <Modals />
    </div>
  )
}

export const App: React.FC = () => {
  return (
    <ModalProvider>
      <AppContent />
    </ModalProvider>
  )
}
