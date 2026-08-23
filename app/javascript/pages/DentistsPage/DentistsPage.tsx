import React from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { useGetClinicsQuery, useGetDentistsQuery, useGetSpecializationsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'

export const DentistsPage: React.FC = () => {
  const navigate = useNavigate()
  // City and specialization live in the path because those are the addresses we
  // want indexed and shared. The free-text query and the clinic filter stay in
  // the query string: they are refinements, not pages.
  const { citySlug, specializationSlug } = useParams()
  const [searchParams, setSearchParams] = useSearchParams()
  const selectedQuery = searchParams.get('query') ?? undefined
  const selectedClinicId = searchParams.get('clinicId') ?? undefined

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
    citySlug,
    clinicId: selectedClinicId,
    query: selectedQuery,
    specializationSlug,
  })

  const cityNames = React.useMemo(() => (
    new Map((clinicsData?.clinics ?? []).map((clinic) => [clinic.citySlug, clinic.city]))
  ), [clinicsData?.clinics])

  const selectedCity = citySlug ? cityNames.get(citySlug) ?? citySlug : undefined
  const selectedSpecialization = specializationSlug
    ? specializationsData?.specializations.find((item) => item.slug === specializationSlug)
    : undefined

  // Changing a path filter is a navigation; changing a refinement is not.
  const goToFilters = React.useCallback((next: { citySlug?: string; specializationSlug?: string }) => {
    const path = next.citySlug
      ? ['/dentists', next.citySlug, next.specializationSlug].filter(Boolean).join('/')
      : '/dentists'
    const search = searchParams.toString()

    navigate(search ? `${path}?${search}` : path)
  }, [navigate, searchParams])

  const setRefinement = React.useCallback((key: 'query' | 'clinicId', value?: string) => {
    const next = new URLSearchParams(searchParams)
    if (value) next.set(key, value)
    else next.delete(key)
    setSearchParams(next, { replace: true })
  }, [searchParams, setSearchParams])

  const cities = React.useMemo(() => (
    Array.from(cityNames.entries()).sort((left, right) => left[1].localeCompare(right[1], 'ru'))
  ), [cityNames])

  const clinicOptions = React.useMemo(() => (
    (clinicsData?.clinics ?? []).filter((clinic) => !citySlug || clinic.citySlug === citySlug)
  ), [clinicsData?.clinics, citySlug])

  // A clinic filter that no longer belongs to the chosen city is meaningless.
  React.useEffect(() => {
    if (!selectedClinicId) return
    if (clinicOptions.some((clinic) => clinic.id === selectedClinicId)) return

    setRefinement('clinicId', undefined)
  }, [clinicOptions, selectedClinicId, setRefinement])

  const resultTitle = React.useMemo(() => {
    if (selectedSpecialization && selectedCity) return `${selectedSpecialization.name}, ${selectedCity}`
    if (selectedQuery && selectedCity) return `${selectedQuery}, ${selectedCity}`
    if (selectedQuery) return selectedQuery
    if (selectedCity) return `Стоматологи, ${selectedCity}`
    return 'Каталог стоматологов'
  }, [selectedCity, selectedQuery, selectedSpecialization])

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

          <Button variant="outline" onClick={() => navigate('/')}>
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
              onChange={(event) => setRefinement('query', event.target.value || undefined)}
              placeholder="Например, имплантация или ортодонт"
              className="h-12 rounded-2xl border-slate-200 bg-white px-4 shadow-none"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">
              Город
            </label>
            <select
              value={citySlug ?? ''}
              onChange={(event) => goToFilters({ citySlug: event.target.value || undefined, specializationSlug })}
              disabled={clinicsLoading || Boolean(clinicsError)}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100 disabled:cursor-not-allowed disabled:opacity-50"
            >
              <option value="">Все города</option>
              {cities.map(([slug, name]) => (
                <option key={slug} value={slug}>
                  {name}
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
              onChange={(event) => setRefinement('clinicId', event.target.value || undefined)}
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
              value={specializationSlug ?? ''}
              onChange={(event) => goToFilters({ citySlug, specializationSlug: event.target.value || undefined })}
              disabled={specializationsLoading || Boolean(specializationsError) || !citySlug}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100 disabled:cursor-not-allowed disabled:opacity-50"
            >
              <option value="">{citySlug ? 'Все специализации' : 'Сначала выберите город'}</option>
              {specializationsData?.specializations.map((specialization) => (
                <option key={specialization.id} value={specialization.slug}>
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

                  <Button variant="outline" onClick={() => navigate(`/dentist/${dentist.id}`)}>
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
                  <Button onClick={() => navigate(`/dentist/${dentist.id}`)}>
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

function getInitials(fullName: string): string {
  return fullName
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('')
}
