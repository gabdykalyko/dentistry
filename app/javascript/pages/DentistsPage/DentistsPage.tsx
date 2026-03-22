import React from 'react'
import { useGetClinicsQuery, useGetDentistsQuery, useGetSpecializationsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'

const getInitialFilters = (): {
  city?: string
  clinicId?: string
  specializationId?: string
} => {
  const searchParams = new URLSearchParams(window.location.search)

  return {
    city: searchParams.get('city') || undefined,
    clinicId: searchParams.get('clinicId') || undefined,
    specializationId: searchParams.get('specializationId') || undefined,
  }
}

export const DentistsPage: React.FC = () => {
  const [filters, setFilters] = React.useState(getInitialFilters)
  const selectedCity = filters.city
  const selectedClinicId = filters.clinicId
  const selectedSpecializationId = filters.specializationId

  const {
    data: clinicsData,
    error: clinicsError,
    isLoading: clinicsLoading,
  } = useGetClinicsQuery()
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
    city: selectedCity,
    clinicId: selectedClinicId,
    specializationId: selectedSpecializationId,
  })

  React.useEffect(() => {
    const url = new URL(window.location.href)

    setOrDeleteSearchParam(url, 'city', selectedCity)
    setOrDeleteSearchParam(url, 'clinicId', selectedClinicId)
    setOrDeleteSearchParam(url, 'specializationId', selectedSpecializationId)

    window.history.replaceState({}, '', `${url.pathname}${url.search}`)
  }, [selectedCity, selectedClinicId, selectedSpecializationId])

  const cities = React.useMemo(() => (
    Array.from(new Set((clinicsData?.clinics ?? []).map((clinic) => clinic.city))).sort((left, right) => (
      left.localeCompare(right, 'ru')
    ))
  ), [clinicsData?.clinics])

  const clinicOptions = React.useMemo(() => (
    (clinicsData?.clinics ?? []).filter((clinic) => !selectedCity || clinic.city === selectedCity)
  ), [clinicsData?.clinics, selectedCity])

  React.useEffect(() => {
    if (!selectedClinicId) return
    if (clinicOptions.some((clinic) => clinic.id === selectedClinicId)) return

    setFilters((current) => ({ ...current, clinicId: undefined }))
  }, [clinicOptions, selectedClinicId])

  const handleFilterChange = React.useCallback((
    key: 'city' | 'clinicId' | 'specializationId',
    value?: string
  ) => {
    setFilters((current) => {
      if (key === 'city') {
        return {
          ...current,
          city: value,
          clinicId: undefined,
        }
      }

      return {
        ...current,
        [key]: value,
      }
    })
  }, [])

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
            Фильтруйте врачей по городу, клинике и специализации, чтобы быстрее найти
            подходящий вариант.
          </p>
        </div>

        <Button variant="outline" onClick={() => window.location.assign('/')}>
          На главную
        </Button>
      </div>

      <div className="bg-white rounded-xl shadow-md p-6 mb-8">
        <div className="grid gap-4 md:grid-cols-3">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Город
            </label>
            <select
              value={selectedCity ?? ''}
              onChange={(event) => handleFilterChange('city', event.target.value || undefined)}
              disabled={clinicsLoading || Boolean(clinicsError)}
              className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 bg-white"
            >
              <option value="">Все города</option>
              {cities.map((city) => (
                <option key={city} value={city}>
                  {city}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Клиника
            </label>
            <select
              value={selectedClinicId ?? ''}
              onChange={(event) => handleFilterChange('clinicId', event.target.value || undefined)}
              disabled={clinicsLoading || Boolean(clinicsError)}
              className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 bg-white"
            >
              <option value="">Все клиники</option>
              {clinicOptions.map((clinic) => (
                <option key={clinic.id} value={clinic.id}>
                  {clinic.name}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Специализация
            </label>
            <select
              value={selectedSpecializationId ?? ''}
              onChange={(event) => handleFilterChange('specializationId', event.target.value || undefined)}
              disabled={specializationsLoading || Boolean(specializationsError)}
              className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 bg-white"
            >
              <option value="">Все специализации</option>
              {specializationsData?.specializations.map((specialization) => (
                <option key={specialization.id} value={specialization.id}>
                  {specialization.name}
                </option>
              ))}
            </select>
          </div>
        </div>
      </div>

      <div className="flex items-center justify-between mb-6">
        <h3 className="text-2xl font-bold text-gray-900">Результаты</h3>
        <p className="text-sm text-gray-500">
          {dentistsData?.dentists.length ?? 0} найдено
        </p>
      </div>

      {specializationsError || clinicsError || dentistsError ? (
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

function setOrDeleteSearchParam(url: URL, key: string, value?: string): void {
  if (value) {
    url.searchParams.set(key, value)
    return
  }

  url.searchParams.delete(key)
}
