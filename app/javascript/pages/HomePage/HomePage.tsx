import React from 'react'
import { useNavigate } from 'react-router-dom'
import { useGetClinicsQuery, useGetServicesQuery, useGetSpecializationsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'

export const HomePage: React.FC = () => {
  const navigate = useNavigate()
  const [query, setQuery] = React.useState('')
  const [selectedCitySlug, setSelectedCitySlug] = React.useState<string>('')
  const { data: clinicsData } = useGetClinicsQuery()
  const { data: specializationsData } = useGetSpecializationsQuery()
  const { data: servicesData } = useGetServicesQuery()

  const cities = React.useMemo(() => {
    const names = new Map((clinicsData?.clinics ?? []).map((clinic) => [clinic.citySlug, clinic.city]))

    return Array.from(names.entries()).sort((left, right) => left[1].localeCompare(right[1], 'ru'))
  }, [clinicsData?.clinics])

  React.useEffect(() => {
    if (selectedCitySlug || !cities.length) return
    setSelectedCitySlug(cities[0]?.[0] ?? '')
  }, [cities, selectedCitySlug])

  // The city is a path segment, the text query is a refinement.
  const dentistsPath = React.useCallback((text?: string) => {
    const base = selectedCitySlug ? `/dentists/${selectedCitySlug}` : '/dentists'
    const trimmed = text?.trim()

    return trimmed ? `${base}?query=${encodeURIComponent(trimmed)}` : base
  }, [selectedCitySlug])

  const handleSearch = React.useCallback(() => {
    navigate(dentistsPath(query))
  }, [dentistsPath, navigate, query])

  const handleQuickSearch = React.useCallback((nextQuery: string) => {
    setQuery(nextQuery)
    navigate(dentistsPath(nextQuery))
  }, [dentistsPath, navigate])

  const popularSpecializations = React.useMemo(() => (
    (specializationsData?.specializations ?? []).slice(0, 6)
  ), [specializationsData?.specializations])

  const popularServices = React.useMemo(() => (
    (servicesData?.services ?? []).slice(0, 6)
  ), [servicesData?.services])

  return (
    <main className="bg-slate-50">
      <section className="relative overflow-hidden bg-[linear-gradient(135deg,#2f85b9_0%,#61b8d8_58%,#92d7df_100%)]">
        <div className="absolute inset-y-0 right-[-10%] hidden w-136 rounded-full bg-white/15 blur-3xl lg:block" />
        <div className="mx-auto max-w-7xl px-4 py-16 sm:py-20 lg:px-6 lg:py-24">
          <div className="max-w-3xl">
            <p className="text-sm font-semibold uppercase tracking-[0.28em] text-cyan-50/80">
              Dentistry marketplace
            </p>
            <h1 className="mt-5 text-4xl font-bold leading-tight text-white sm:text-5xl">
              Найдите врача, клинику или процедуру в вашем городе
            </h1>
            <p className="mt-5 max-w-2xl text-lg leading-8 text-cyan-50/90">
              Начните с запроса и города, сравните стоматологов и отправьте заявку на
              прием без лишних шагов.
            </p>

            <div className="mt-8 rounded-3xl bg-white p-4 shadow-2xl shadow-sky-900/15">
              <div className="grid gap-3 md:grid-cols-[minmax(0,1.8fr)_minmax(0,1fr)_auto]">
                <Input
                  value={query}
                  onChange={(event) => setQuery(event.target.value)}
                  placeholder="Врач, клиника или процедура"
                  className="h-14 rounded-2xl border-slate-200 bg-slate-50 px-4 text-base shadow-none"
                />
                <select
                  value={selectedCitySlug}
                  onChange={(event) => setSelectedCitySlug(event.target.value)}
                  className="h-14 w-full rounded-2xl border border-slate-200 bg-slate-50 px-4 text-base text-slate-900 outline-hidden transition focus:border-sky-400 focus:ring-4 focus:ring-sky-100"
                >
                  <option value="">Выберите город</option>
                  {cities.map(([slug, name]) => (
                    <option key={slug} value={slug}>
                      {name}
                    </option>
                  ))}
                </select>
                <Button
                  size="lg"
                  className="h-14 rounded-2xl px-8"
                  onClick={handleSearch}
                  disabled={!selectedCitySlug}
                >
                  Найти
                </Button>
              </div>

              <div className="mt-4 flex flex-wrap gap-3">
                <QuickLink
                  title="Врачи"
                  description="Подбор врача под ваш запрос"
                  onClick={() => navigate(selectedCitySlug ? `/dentists/${selectedCitySlug}` : '/dentists')}
                />
                <QuickLink
                  title="Клиники"
                  description="Смотрите клиники по городу"
                  onClick={() => navigate(selectedCitySlug ? `/clinics/${selectedCitySlug}` : '/clinics')}
                />
                <QuickLink
                  title="Процедуры"
                  description="Ищите прием по процедурам"
                  onClick={() => navigate(selectedCitySlug ? `/procedures/${selectedCitySlug}` : '/procedures')}
                />
              </div>
            </div>

            <div className="mt-6 flex flex-wrap items-center gap-4 text-sm text-cyan-50/90">
              <span className="rounded-full bg-white/15 px-4 py-2">Без скрытых комиссий</span>
              <span className="rounded-full bg-white/15 px-4 py-2">Быстрый поиск по городу</span>
              <span className="rounded-full bg-white/15 px-4 py-2">Заявка на прием онлайн</span>
            </div>
          </div>
        </div>
      </section>

      <section className="mx-auto max-w-7xl px-4 py-12 sm:py-16 lg:px-6">
        <div className="grid gap-6 lg:grid-cols-[1.3fr_0.7fr]">
          <div className="rounded-3xl bg-white p-8 shadow-xs ring-1 ring-slate-200">
            <div className="flex items-center justify-between gap-4 border-b border-slate-100 pb-4">
              <div>
                <h2 className="text-2xl font-bold text-slate-900">Популярные специализации</h2>
                <p className="mt-2 text-sm text-slate-500">
                  Быстрый старт для пользователей, которые уже знают, какой врач нужен.
                </p>
              </div>
              <span className="text-sm font-medium text-slate-400">
                {specializationsData?.specializations.length ?? 0}
              </span>
            </div>

            <div className="mt-6 flex flex-wrap gap-3">
              {popularSpecializations.map((specialization) => (
                <button
                  key={specialization.id}
                  type="button"
                  onClick={() => (selectedCitySlug
                    ? navigate(`/dentists/${selectedCitySlug}/${specialization.slug}`)
                    : handleQuickSearch(specialization.name))}
                  className="rounded-full border border-sky-100 bg-sky-50 px-4 py-2 text-sm font-medium text-sky-700 transition hover:border-sky-200 hover:bg-sky-100"
                >
                  {specialization.name}
                </button>
              ))}
            </div>
          </div>

          <div className="rounded-3xl bg-slate-900 p-8 text-white shadow-xs">
            <h2 className="text-2xl font-bold">Для врачей и клиник</h2>
            <p className="mt-3 text-sm leading-6 text-slate-300">
              Подключайте профиль врача, добавляйте клинику и принимайте заявки из
              каталога.
            </p>

            <div className="mt-6 space-y-3">
              <Button className="w-full justify-center" size="lg">
                Создать профиль врача
              </Button>
              <Button variant="outline" className="w-full justify-center border-white/30 text-white hover:bg-white/10" size="lg">
                Зарегистрировать клинику
              </Button>
            </div>
          </div>
        </div>

        <div className="mt-6 rounded-3xl bg-white p-8 shadow-xs ring-1 ring-slate-200">
          <div className="flex items-center justify-between gap-4 border-b border-slate-100 pb-4">
            <div>
              <h2 className="text-2xl font-bold text-slate-900">Популярные процедуры</h2>
              <p className="mt-2 text-sm text-slate-500">
                Для пользователей, которые мыслят проблемой или услугой, а не названием
                специализации.
              </p>
            </div>
            <span className="text-sm font-medium text-slate-400">
              {servicesData?.services.length ?? 0}
            </span>
          </div>

          <div className="mt-6 grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
            {popularServices.map((service) => (
              <button
                key={service.id}
                type="button"
                onClick={() => (selectedCitySlug
                  ? navigate(`/procedures/${selectedCitySlug}/${service.slug}`)
                  : handleQuickSearch(service.name))}
                className="rounded-2xl border border-slate-200 px-4 py-4 text-left transition hover:border-sky-200 hover:bg-sky-50"
              >
                <p className="font-semibold text-slate-900">{service.name}</p>
                <p className="mt-1 text-sm text-slate-500">{service.category}</p>
              </button>
            ))}
          </div>
        </div>
      </section>
    </main>
  )
}

interface QuickLinkProps {
  title: string
  description: string
  onClick: () => void
}

const QuickLink: React.FC<QuickLinkProps> = ({ title, description, onClick }) => (
  <button
    type="button"
    onClick={onClick}
    className="flex min-w-52 flex-1 items-center justify-between rounded-2xl bg-sky-50 px-5 py-4 text-left transition hover:bg-sky-100"
  >
    <div>
      <p className="font-semibold text-sky-900">{title}</p>
      <p className="mt-1 text-sm text-sky-700">{description}</p>
    </div>
    <span className="text-xl text-sky-500">→</span>
  </button>
)
