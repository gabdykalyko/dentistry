import React from 'react'
import { Button } from '@shared/ui/Button'
import { useGetSpecializationsQuery } from '@shared/api/generated/types'

export const HomePage: React.FC = () => {
  const [selectedSpecializationId, setSelectedSpecializationId] = React.useState<string | undefined>(undefined)
  const { data: specializationsData } = useGetSpecializationsQuery()

  const handleSearch = React.useCallback(() => {
    const url = new URL('/dentists', window.location.origin)

    if (selectedSpecializationId) {
      url.searchParams.set('specializationId', selectedSpecializationId)
    }

    window.location.assign(`${url.pathname}${url.search}`)
  }, [selectedSpecializationId])

  return (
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
          <label className="block text-left text-sm font-medium text-gray-700 mb-2">
            Специализация
          </label>
          <select
            value={selectedSpecializationId ?? ''}
            onChange={(event) => setSelectedSpecializationId(event.target.value || undefined)}
            className="w-full px-4 py-4 text-lg border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 bg-white"
          >
            <option value="">Все специализации</option>
            {specializationsData?.specializations.map((specialization) => (
              <option key={specialization.id} value={specialization.id}>
                {specialization.name}
              </option>
            ))}
          </select>
          <Button className="mt-4" size="lg" onClick={handleSearch}>
            Найти врача
          </Button>
        </div>
      </div>

      {/* CTA for professionals */}
      <div className="mt-24 bg-white rounded-lg shadow-md p-8">
        <h3 className="text-2xl font-bold text-center mb-6">
          Для врачей и клиник
        </h3>
        <div className="flex gap-4 justify-center flex-wrap">
          <Button variant="outline" size="lg">
            Создать профиль врача
          </Button>
          <Button variant="outline" size="lg">
            Зарегистрировать клинику
          </Button>
        </div>
      </div>
    </main>
  )
}
