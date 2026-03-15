import React from 'react'
import { Button } from '@shared/ui/Button'
import { useGetDentistsQuery, useGetSpecializationsQuery } from '@shared/api/generated/types'

const getInitialSpecializationId = (): string | undefined => {
  const searchParams = new URLSearchParams(window.location.search)
  return searchParams.get('specializationId') || undefined
}

export const DentistsPage: React.FC = () => {
  const [selectedSpecializationId, setSelectedSpecializationId] = React.useState<string | undefined>(
    getInitialSpecializationId
  )

  const {
    data: specializationsData,
    error: specializationsError,
    isLoading: specializationsLoading,
  } = useGetSpecializationsQuery()
  const {
    data: dentistsData,
    error: dentistsError,
    isLoading: dentistsLoading,
  } = useGetDentistsQuery({
    specializationId: selectedSpecializationId,
  })

  React.useEffect(() => {
    const url = new URL(window.location.href)

    if (selectedSpecializationId) {
      url.searchParams.set('specializationId', selectedSpecializationId)
    } else {
      url.searchParams.delete('specializationId')
    }

    window.history.replaceState({}, '', `${url.pathname}${url.search}`)
  }, [selectedSpecializationId])

  return (
    <main className="max-w-7xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-blue-600 font-semibold">
            Каталог врачей
          </p>
          <h2 className="mt-2 text-4xl font-bold text-gray-900">
            Найдите стоматолога под ваш запрос
          </h2>
          <p className="mt-3 text-lg text-gray-600 max-w-2xl">
            Пока это первая версия поиска: можно фильтровать по специализации и смотреть,
            в каких клиниках работает врач.
          </p>
        </div>

        <Button variant="outline" onClick={() => window.location.assign('/')}>
          На главную
        </Button>
      </div>

      <div className="bg-white rounded-xl shadow-md p-6 mb-8">
        <label className="block text-sm font-medium text-gray-700 mb-2">
          Специализация
        </label>
        <select
          value={selectedSpecializationId ?? ''}
          onChange={(event) => setSelectedSpecializationId(event.target.value || undefined)}
          disabled={specializationsLoading || Boolean(specializationsError)}
          className="w-full md:max-w-md px-4 py-3 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 bg-white"
        >
          <option value="">Все специализации</option>
          {specializationsData?.specializations.map((specialization) => (
            <option key={specialization.id} value={specialization.id}>
              {specialization.name}
            </option>
          ))}
        </select>
      </div>

      <div className="flex items-center justify-between mb-6">
        <h3 className="text-2xl font-bold text-gray-900">Результаты</h3>
        <p className="text-sm text-gray-500">
          {dentistsData?.dentists.length ?? 0} найдено
        </p>
      </div>

      {specializationsError || dentistsError ? (
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить данные. Проверьте, что приложение открыто через Rails-сервер
          на `http://localhost:3000`, и что `bin/rails server` запущен.
        </div>
      ) : dentistsLoading ? (
        <div className="text-gray-500">Загрузка врачей...</div>
      ) : dentistsData?.dentists.length ? (
        <div className="grid gap-4 md:grid-cols-2">
          {dentistsData.dentists.map((dentist) => (
            <article key={dentist.id} className="bg-white rounded-xl shadow-md p-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <h4 className="text-xl font-semibold text-gray-900">{dentist.fullName}</h4>
                  {dentist.yearsOfExperience ? (
                    <p className="text-sm text-gray-500 mt-1">
                      Опыт: {dentist.yearsOfExperience} лет
                    </p>
                  ) : null}
                </div>
                <Button variant="outline" onClick={() => window.location.assign(`/dentists/${dentist.id}`)}>
                  Профиль
                </Button>
              </div>

              {dentist.specializations.length ? (
                <p className="mt-3 text-sm text-blue-700">
                  {dentist.specializations.map((specialization) => specialization.name).join(', ')}
                </p>
              ) : null}

              {dentist.bio ? (
                <p className="mt-3 text-gray-600 line-clamp-3">{dentist.bio}</p>
              ) : (
                <p className="mt-3 text-gray-400">Описание пока не добавлено</p>
              )}

              {dentist.clinics.length ? (
                <p className="mt-4 text-sm text-gray-500">
                  Клиники: {dentist.clinics.map((clinic) => `${clinic.name} (${clinic.city})`).join(', ')}
                </p>
              ) : (
                <p className="mt-4 text-sm text-gray-400">Клиники пока не указаны</p>
              )}
            </article>
          ))}
        </div>
      ) : (
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Врачи пока не найдены. Попробуйте изменить фильтр.
        </div>
      )}
    </main>
  )
}
