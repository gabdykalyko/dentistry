import React from 'react'
import { useGetClinicsQuery, useGetDentistsQuery, useGetSpecializationsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'

const getInitialFilters = (): {
  city?: string
  clinicId?: string
  query?: string
  specializationId?: string
} => {
  const searchParams = new URLSearchParams(window.location.search)

  return {
    city: searchParams.get('city') || undefined,
    clinicId: searchParams.get('clinicId') || undefined,
    query: searchParams.get('query') || undefined,
    specializationId: searchParams.get('specializationId') || undefined,
  }
}

export const DentistsPage: React.FC = () => {
  const [filters, setFilters] = React.useState(getInitialFilters)
  const selectedCity = filters.city
  const selectedClinicId = filters.clinicId
  const selectedQuery = filters.query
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
    query: selectedQuery,
    specializationId: selectedSpecializationId,
  })

  React.useEffect(() => {
    const url = new URL(window.location.href)

    setOrDeleteSearchParam(url, 'city', selectedCity)
    setOrDeleteSearchParam(url, 'clinicId', selectedClinicId)
    setOrDeleteSearchParam(url, 'query', selectedQuery)
    setOrDeleteSearchParam(url, 'specializationId', selectedSpecializationId)

    window.history.replaceState({}, '', `${url.pathname}${url.search}`)
  }, [selectedCity, selectedClinicId, selectedQuery, selectedSpecializationId])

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
    key: 'city' | 'clinicId' | 'query' | 'specializationId',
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

  const resultTitle = React.useMemo(() => {
    if (selectedQuery && selectedCity) return `${selectedQuery}, ${selectedCity}`
    if (selectedQuery) return selectedQuery
    if (selectedCity) return `Стоматологи, ${selectedCity}`
    return 'Каталог стоматологов'
  }, [selectedCity, selectedQuery])

  return (
    <main className="max-w-7xl mx-auto px-4 py-12">
      <div className="rounded-4xl bg-[linear-gradient(135deg,#eff8ff_0%,#f8fbff_100%)] p-8 shadow-xs ring-1 ring-sky-100">
        <div className="flex items-start justify-between gap-6 flex-wrap">
          <div className="max-w-3xl">
            <p className="text-sm uppercase tracking-[0.2em] text-sky-600 font-semibold">
              Каталог врачей
            </p>
            <h1 className="mt-2 text-4xl font-bold text-slate-900">
              {resultTitle}
            </h1>
            <p className="mt-3 text-lg text-slate-600">
              Поиск начинается с запроса и города. Дальше можно уточнить специализацию
              и клинику, чтобы быстрее выбрать подходящего врача.
            </p>
          </div>

          <Button variant="outline" onClick={() => window.location.assign('/')}>
            На главную
          </Button>
        </div>

        <div className="mt-8 grid gap-4 xl:grid-cols-[1.4fr_0.9fr_1fr_1fr]">
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">
              Врач, клиника или процедура
            </label>
            <Input
              value={selectedQuery ?? ''}
              onChange={(event) => handleFilterChange('query', event.target.value || undefined)}
              placeholder="Например, имплантация или ортодонт"
              className="h-12 rounded-2xl border-slate-200 bg-white px-4 shadow-none"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">
              Город
            </label>
            <select
              value={selectedCity ?? ''}
              onChange={(event) => handleFilterChange('city', event.target.value || undefined)}
              disabled={clinicsLoading || Boolean(clinicsError)}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100 disabled:cursor-not-allowed disabled:opacity-50"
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
            <label className="block text-sm font-medium text-slate-700 mb-2">
              Клиника
            </label>
            <select
              value={selectedClinicId ?? ''}
              onChange={(event) => handleFilterChange('clinicId', event.target.value || undefined)}
              disabled={clinicsLoading || Boolean(clinicsError)}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100 disabled:cursor-not-allowed disabled:opacity-50"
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
            <label className="block text-sm font-medium text-slate-700 mb-2">
              Специализация
            </label>
            <select
              value={selectedSpecializationId ?? ''}
              onChange={(event) => handleFilterChange('specializationId', event.target.value || undefined)}
              disabled={specializationsLoading || Boolean(specializationsError)}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100 disabled:cursor-not-allowed disabled:opacity-50"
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

      <div className="mt-8 flex items-center justify-between gap-4 flex-wrap">
        <div>
          <h2 className="text-2xl font-bold text-slate-900">Результаты</h2>
          <p className="mt-1 text-sm text-slate-500">
            {selectedQuery ? `По запросу “${selectedQuery}”` : 'По всем врачам'}{selectedCity ? ` в городе ${selectedCity}` : ''}
          </p>
        </div>
        <p className="rounded-full bg-slate-100 px-4 py-2 text-sm font-medium text-slate-600">
          {dentistsData?.dentists.length ?? 0} найдено
        </p>
      </div>

      {specializationsError || clinicsError || dentistsError ? (
        <div className="mt-6 bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить данные. Проверьте, что приложение открыто через Rails-сервер
          на `http://localhost:3000`, и что `bin/rails server` запущен.
        </div>
      ) : dentistsLoading ? (
        <div className="mt-6 text-slate-500">Загрузка врачей...</div>
      ) : dentistsData?.dentists.length ? (
        <div className="mt-6 grid gap-5 md:grid-cols-2">
          {dentistsData.dentists.map((dentist) => {
            const primaryClinic = dentist.clinics[0]

            return (
              <article
                key={dentist.id}
                className="rounded-[1.75rem] bg-white p-6 shadow-xs ring-1 ring-slate-200 transition hover:-translate-y-0.5 hover:shadow-md"
              >
                <div className="flex items-start justify-between gap-4">
                  <div className="flex items-center gap-4">
                    <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-sky-100 text-xl font-semibold text-sky-700">
                      {getInitials(dentist.fullName)}
                    </div>
                    <div>
                      <h3 className="text-xl font-semibold text-slate-900">{dentist.fullName}</h3>
                      {dentist.specializations.length ? (
                        <p className="mt-1 text-sm text-sky-700">
                          {dentist.specializations.map((specialization) => specialization.name).join(', ')}
                        </p>
                      ) : (
                        <p className="mt-1 text-sm text-slate-400">Специализация пока не указана</p>
                      )}
                    </div>
                  </div>

                  <Button variant="outline" onClick={() => window.location.assign(`/dentists/${dentist.id}`)}>
                    Профиль
                  </Button>
                </div>

                <div className="mt-5 grid gap-4 sm:grid-cols-2">
                  <div className="rounded-2xl bg-slate-50 p-4">
                    <p className="text-xs font-semibold uppercase tracking-[0.18em] text-slate-400">
                      Опыт
                    </p>
                    <p className="mt-2 text-lg font-semibold text-slate-900">
                      {dentist.yearsOfExperience ? `${dentist.yearsOfExperience} лет` : 'Уточняется'}
                    </p>
                  </div>

                  <div className="rounded-2xl bg-slate-50 p-4">
                    <p className="text-xs font-semibold uppercase tracking-[0.18em] text-slate-400">
                      Где принимает
                    </p>
                    <p className="mt-2 text-lg font-semibold text-slate-900">
                      {primaryClinic ? primaryClinic.name : 'Клиника не указана'}
                    </p>
                    {primaryClinic ? (
                      <p className="mt-1 text-sm text-slate-500">{primaryClinic.city}</p>
                    ) : null}
                  </div>
                </div>

                {dentist.bio ? (
                  <p className="mt-5 text-slate-600 line-clamp-3">{dentist.bio}</p>
                ) : (
                  <p className="mt-5 text-slate-400">Описание пока не добавлено</p>
                )}

                <div className="mt-6 flex items-center justify-between gap-4 rounded-2xl border border-sky-100 bg-sky-50 px-4 py-4">
                  <div>
                    <p className="text-sm font-medium text-sky-900">Готовы отправить заявку?</p>
                    <p className="mt-1 text-sm text-sky-700">
                      Откройте профиль врача и выберите клинику для записи.
                    </p>
                  </div>
                  <Button onClick={() => window.location.assign(`/dentists/${dentist.id}`)}>
                    Записаться
                  </Button>
                </div>
              </article>
            )
          })}
        </div>
      ) : (
        <div className="mt-6 bg-white rounded-[1.75rem] shadow-xs ring-1 ring-slate-200 p-10 text-center">
          <h3 className="text-xl font-semibold text-slate-900">Ничего не найдено</h3>
          <p className="mt-3 text-slate-500">
            Попробуйте изменить запрос, убрать часть фильтров или выбрать другой город.
          </p>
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

function getInitials(fullName: string): string {
  return fullName
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('')
}
