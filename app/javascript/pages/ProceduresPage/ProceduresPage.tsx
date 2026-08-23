import React from 'react'
import { useGetClinicsQuery, useGetServicesQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'

export const ProceduresPage: React.FC = () => {
  const { data: servicesData, error, isLoading } = useGetServicesQuery()
  const { data: clinicsData } = useGetClinicsQuery()
  const [selectedCity, setSelectedCity] = React.useState<string>('')

  const cities = React.useMemo(() => (
    Array.from(new Set((clinicsData?.clinics ?? []).map((clinic) => clinic.city))).sort((left, right) => (
      left.localeCompare(right, 'ru')
    ))
  ), [clinicsData?.clinics])

  React.useEffect(() => {
    const searchParams = new URLSearchParams(window.location.search)
    const city = searchParams.get('city') || ''

    if (city) {
      setSelectedCity(city)
      return
    }

    if (!selectedCity && cities.length) {
      setSelectedCity(cities[0] ?? '')
    }
  }, [cities, selectedCity])

  React.useEffect(() => {
    const url = new URL(window.location.href)
    if (selectedCity) {
      url.searchParams.set('city', selectedCity)
    } else {
      url.searchParams.delete('city')
    }
    window.history.replaceState({}, '', `${url.pathname}${url.search}`)
  }, [selectedCity])

  const groupedServices = React.useMemo(() => {
    const groups = new Map<string, Array<NonNullable<typeof servicesData>['services'][number]>>()

    for (const service of servicesData?.services ?? []) {
      const key = service.category || 'Другое'
      const current = groups.get(key) ?? []
      current.push(service)
      groups.set(key, current)
    }

    return Array.from(groups.entries()).sort(([left], [right]) => left.localeCompare(right, 'ru'))
  }, [servicesData?.services])

  return (
    <main className="mx-auto max-w-7xl px-4 py-12">
      <section className="rounded-[2rem] bg-[linear-gradient(135deg,#f7fbff_0%,#eef6ff_100%)] p-8 shadow-sm ring-1 ring-sky-100">
        <div className="flex items-start justify-between gap-6 flex-wrap">
          <div className="max-w-3xl">
            <p className="text-sm uppercase tracking-[0.2em] text-sky-600 font-semibold">
              Процедуры
            </p>
            <h1 className="mt-2 text-4xl font-bold text-slate-900">
              Процедуры{selectedCity ? ` в городе ${selectedCity}` : ''}
            </h1>
            <p className="mt-3 text-lg text-slate-600">
              Для пользователей, которые мыслят услугой или проблемой. Выберите
              процедуру и перейдите к врачам в нужном городе.
            </p>
          </div>

          <div className="flex gap-3 flex-wrap">
            <select
              value={selectedCity}
              onChange={(event) => setSelectedCity(event.target.value)}
              className="h-10 rounded-xl border border-slate-200 bg-white px-4 text-slate-900 outline-none transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100"
            >
              <option value="">Выберите город</option>
              {cities.map((city) => (
                <option key={city} value={city}>
                  {city}
                </option>
              ))}
            </select>
            <Button variant="outline" onClick={() => window.location.assign('/')}>
              На главную
            </Button>
          </div>
        </div>
      </section>

      {error ? (
        <div className="mt-6 rounded-xl border border-red-200 bg-red-50 p-6 text-red-700">
          Не удалось загрузить процедуры.
        </div>
      ) : isLoading ? (
        <div className="mt-6 text-slate-500">Загрузка процедур...</div>
      ) : (
        <div className="mt-8 space-y-6">
          {groupedServices.map(([category, services]) => (
            <section key={category} className="rounded-[1.75rem] bg-white p-8 shadow-sm ring-1 ring-slate-200">
              <div className="flex items-center justify-between gap-4 border-b border-slate-100 pb-4">
                <div>
                  <h2 className="text-2xl font-bold text-slate-900">{category}</h2>
                  <p className="mt-1 text-sm text-slate-500">
                    {services.length} процедур{pluralizeServices(services.length)} в этой категории
                  </p>
                </div>
              </div>

              <div className="mt-6 grid gap-3 md:grid-cols-2 xl:grid-cols-3">
                {services.map((service) => (
                  <button
                    key={service.id}
                    type="button"
                    onClick={() => window.location.assign(`/dentists?query=${encodeURIComponent(service.name)}${selectedCity ? `&city=${encodeURIComponent(selectedCity)}` : ''}`)}
                    className="rounded-2xl border border-slate-200 px-4 py-4 text-left transition hover:border-sky-200 hover:bg-sky-50"
                  >
                    <p className="font-semibold text-slate-900">{service.name}</p>
                    {service.description ? (
                      <p className="mt-2 line-clamp-2 text-sm text-slate-500">{service.description}</p>
                    ) : (
                      <p className="mt-2 text-sm text-slate-400">Перейти к врачам и клиникам по этой процедуре.</p>
                    )}
                  </button>
                ))}
              </div>
            </section>
          ))}
        </div>
      )}
    </main>
  )
}

function pluralizeServices(count: number): string {
  if (count % 10 === 1 && count % 100 !== 11) return 'а'
  if ([2, 3, 4].includes(count % 10) && ![12, 13, 14].includes(count % 100)) return 'ы'

  return ''
}
