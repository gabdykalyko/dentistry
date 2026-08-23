import React from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { useGetClinicsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'

export const ClinicsPage: React.FC = () => {
  const navigate = useNavigate()
  // The city is part of the address; the text filter is a refinement.
  const { citySlug } = useParams()
  const [searchParams, setSearchParams] = useSearchParams()
  const textQuery = searchParams.get('query') ?? undefined
  const { data, error, isLoading } = useGetClinicsQuery({ citySlug })
  // The city list has to come from an unfiltered query: taking it from the
  // filtered one would leave the dropdown holding only the city you already
  // picked, with no way back.
  const { data: allClinicsData } = useGetClinicsQuery({})

  const cityNames = React.useMemo(() => (
    new Map((allClinicsData?.clinics ?? []).map((clinic) => [clinic.citySlug, clinic.city]))
  ), [allClinicsData?.clinics])
  const cities = React.useMemo(() => (
    Array.from(cityNames.entries()).sort((left, right) => left[1].localeCompare(right[1], 'ru'))
  ), [cityNames])
  const cityName = citySlug ? cityNames.get(citySlug) ?? citySlug : undefined

  const setTextQuery = React.useCallback((value?: string) => {
    const next = new URLSearchParams(searchParams)
    if (value) next.set('query', value)
    else next.delete('query')
    setSearchParams(next, { replace: true })
  }, [searchParams, setSearchParams])

  const filteredClinics = React.useMemo(() => {
    const normalizedQuery = textQuery?.trim().toLocaleLowerCase('ru')
    if (!normalizedQuery) return data?.clinics ?? []

    return (data?.clinics ?? []).filter((clinic) => [
      clinic.name,
      clinic.description ?? '',
      clinic.address,
      clinic.city,
    ].some((value) => value.toLocaleLowerCase('ru').includes(normalizedQuery)))
  }, [data?.clinics, textQuery])

  const resultTitle = cityName ? `Клиники в городе ${cityName}` : 'Каталог клиник'
  return (
    <main className="mx-auto max-w-7xl px-4 py-12">
      <section className="rounded-4xl bg-[linear-gradient(135deg,#eff8ff_0%,#f8fbff_100%)] p-8 shadow-xs ring-1 ring-sky-100">
        <div className="flex items-start justify-between gap-6 flex-wrap">
          <div className="max-w-3xl">
            <p className="text-sm uppercase tracking-[0.2em] text-sky-600 font-semibold">
              Каталог клиник
            </p>
            <h1 className="mt-2 text-4xl font-bold text-slate-900">{resultTitle}</h1>
            <p className="mt-3 text-lg text-slate-600">
              Выбирайте клинику по городу, описанию и расположению, а затем переходите
              к врачам и услугам внутри профиля.
            </p>
          </div>

          <Button variant="outline" onClick={() => navigate('/')}>
            На главную
          </Button>
        </div>

        <div className="mt-8 grid gap-4 md:grid-cols-[1.4fr_0.8fr]">
          <div>
            <label className="mb-2 block text-sm font-medium text-slate-700">
              Поиск клиники
            </label>
            <Input
              value={textQuery ?? ''}
              onChange={(event) => setTextQuery(event.target.value || undefined)}
              placeholder="Название, адрес или район"
              className="h-12 rounded-2xl border-slate-200 bg-white px-4 shadow-none"
            />
          </div>

          <div>
            <label className="mb-2 block text-sm font-medium text-slate-700">
              Город
            </label>
            <select
              value={citySlug ?? ''}
              onChange={(event) => navigate(event.target.value ? `/clinics/${event.target.value}` : '/clinics')}
              className="h-12 w-full rounded-2xl border border-slate-200 bg-white px-4 text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100"
            >
              <option value="">Все города</option>
              {cities.map(([slug, name]) => (
                <option key={slug} value={slug}>
                  {name}
                </option>
              ))}
            </select>
          </div>
        </div>
      </section>

      <div className="mt-8 flex items-center justify-between gap-4 flex-wrap">
        <div>
          <h2 className="text-2xl font-bold text-slate-900">Результаты</h2>
          <p className="mt-1 text-sm text-slate-500">
            {textQuery ? `По запросу “${textQuery}”` : 'Все клиники каталога'}
          </p>
        </div>
        <p className="rounded-full bg-slate-100 px-4 py-2 text-sm font-medium text-slate-600">
          {filteredClinics.length} найдено
        </p>
      </div>

      {error ? (
        <div className="mt-6 rounded-xl border border-red-200 bg-red-50 p-6 text-red-700">
          Не удалось загрузить клиники.
        </div>
      ) : isLoading ? (
        <div className="mt-6 text-slate-500">Загрузка клиник...</div>
      ) : filteredClinics.length ? (
        <div className="mt-6 grid gap-5">
          {filteredClinics.map((clinic) => (
            <article
              key={clinic.id}
              className="grid gap-6 rounded-[1.75rem] bg-white p-6 shadow-xs ring-1 ring-slate-200 lg:grid-cols-[auto_1.6fr_auto]"
            >
              <div className="flex h-20 w-20 items-center justify-center rounded-3xl bg-sky-100 text-2xl font-semibold text-sky-700">
                {getInitials(clinic.name)}
              </div>

              <div>
                <h3 className="text-2xl font-semibold text-slate-900">{clinic.name}</h3>
                {clinic.description ? (
                  <p className="mt-3 line-clamp-3 text-slate-600">{clinic.description}</p>
                ) : (
                  <p className="mt-3 text-slate-400">Описание клиники пока не добавлено.</p>
                )}

                <div className="mt-4 flex flex-wrap gap-3 text-sm text-slate-500">
                  <span className="rounded-full bg-slate-100 px-3 py-1">{clinic.city}</span>
                  <span className="rounded-full bg-slate-100 px-3 py-1">
                    {clinic.dentists.length} врач{pluralizeCount(clinic.dentists.length)}
                  </span>
                </div>
              </div>

              <div className="flex min-w-[16rem] flex-col justify-between rounded-2xl bg-slate-50 p-4">
                <div>
                  <p className="text-sm font-medium text-slate-900">{clinic.address}</p>
                  <p className="mt-2 text-sm text-slate-500">{clinic.phone}</p>
                </div>

                <div className="mt-4 flex gap-3">
                  <Button variant="outline" className="flex-1" onClick={() => navigate(`/dentists${clinic.citySlug ? `/${clinic.citySlug}` : ''}?clinicId=${clinic.id}`)}>
                    Врачи
                  </Button>
                  <Button className="flex-1" onClick={() => navigate(`/clinic/${clinic.id}`)}>
                    Профиль
                  </Button>
                </div>
              </div>
            </article>
          ))}
        </div>
      ) : (
        <div className="mt-6 rounded-[1.75rem] bg-white p-10 text-center shadow-xs ring-1 ring-slate-200">
          <h3 className="text-xl font-semibold text-slate-900">Клиники не найдены</h3>
          <p className="mt-3 text-slate-500">
            Попробуйте изменить город или сократить поисковый запрос.
          </p>
        </div>
      )}
    </main>
  )
}


function getInitials(value: string): string {
  return value
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('')
}

function pluralizeCount(count: number): string {
  if (count % 10 === 1 && count % 100 !== 11) return ''
  if ([2, 3, 4].includes(count % 10) && ![12, 13, 14].includes(count % 100)) return 'а'

  return 'ей'
}
