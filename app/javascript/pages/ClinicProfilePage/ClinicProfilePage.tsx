import React from 'react'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import {
  useGetClinicQuery,
  useGetCurrentUserQuery,
  useRequestClinicMembershipMutation,
} from '@shared/api/generated/types'

interface ClinicProfilePageProps {
  clinicId?: string
}

export const ClinicProfilePage: React.FC<ClinicProfilePageProps> = ({ clinicId }) => {
  const { data: currentUserData } = useGetCurrentUserQuery()
  const { data, error, isLoading } = useGetClinicQuery(
    { id: clinicId ?? '' },
    { skip: !clinicId }
  )
  const [requestClinicMembership, { isLoading: isRequestingMembership }] = useRequestClinicMembershipMutation()
  const [membershipError, setMembershipError] = React.useState<string | null>(null)

  const currentUser = currentUserData?.currentUser
  const canRequestMembership = Boolean(currentUser?.dentistProfile)

  const handleRequestMembership = React.useCallback(async () => {
    if (!clinicId) return
    setMembershipError(null)

    try {
      const result = await requestClinicMembership({ input: { clinicId } }).unwrap()
      if (result.requestClinicMembership?.errors?.length) {
        setMembershipError(getMutationErrorMessages(result.requestClinicMembership.errors))
        return
      }
      window.location.assign('/account')
    } catch (submitError) {
      console.error('Membership request error:', submitError)
      setMembershipError('Не удалось отправить заявку в клинику.')
    }
  }, [clinicId, requestClinicMembership])

  if (!clinicId) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Не удалось определить клинику.
        </div>
      </main>
    )
  }

  if (error) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить профиль клиники.
        </div>
      </main>
    )
  }

  if (isLoading) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12 text-gray-500">
        Загрузка профиля клиники...
      </main>
    )
  }

  const clinic = data?.clinic

  if (!clinic) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Клиника не найдена.
        </div>
      </main>
    )
  }

  return (
    <main className="max-w-5xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-blue-600 font-semibold">
            Профиль клиники
          </p>
          <h2 className="mt-2 text-4xl font-bold text-gray-900">{clinic.name}</h2>
          <p className="mt-3 text-lg text-gray-600">
            {clinic.city}, {clinic.address}
          </p>
        </div>

        <div className="flex gap-3">
          {canRequestMembership ? (
            <Button onClick={handleRequestMembership} disabled={isRequestingMembership}>
              {isRequestingMembership ? 'Отправка...' : 'Запросить работу в клинике'}
            </Button>
          ) : null}
          <Button variant="outline" onClick={() => window.history.back()}>
            Назад
          </Button>
        </div>
      </div>

      {membershipError ? (
        <div className="mb-6 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          {membershipError}
        </div>
      ) : null}

      <section className="bg-white rounded-xl shadow-md p-8">
        <div className="grid gap-8 lg:grid-cols-[1.2fr_1fr]">
          <div>
            <h3 className="text-xl font-semibold text-gray-900 mb-3">О клинике</h3>
            <p className="text-gray-600 leading-7">
              {clinic.description || 'Описание клиники пока не добавлено.'}
            </p>

            <div className="mt-8">
              <h3 className="text-xl font-semibold text-gray-900 mb-3">Контакты</h3>
              <div className="space-y-2 text-gray-600">
                <p>Телефон: {clinic.phone}</p>
                <p>Email: {clinic.email}</p>
              </div>
            </div>

            <div className="mt-8">
              <h3 className="text-xl font-semibold text-gray-900 mb-3">Филиалы</h3>
              {clinic.branchNames.length ? (
                <div className="flex flex-wrap gap-2">
                  {clinic.branchNames.map((branchName) => (
                    <span
                      key={branchName}
                      className="inline-flex rounded-full bg-slate-100 px-3 py-1 text-sm text-slate-700"
                    >
                      {branchName}
                    </span>
                  ))}
                </div>
              ) : (
                <p className="text-gray-500">Филиалы пока не указаны.</p>
              )}
            </div>

            <div className="mt-8">
              <h3 className="text-xl font-semibold text-gray-900 mb-3">Услуги</h3>
              {clinic.services.length ? (
                <div className="space-y-3">
                  {clinic.services.map((clinicService) => (
                    <div key={clinicService.id} className="rounded-lg bg-slate-50 p-4">
                      <p className="font-medium text-gray-900">
                        {clinicService.service.name}
                        {clinicService.serviceVariant ? ` · ${clinicService.serviceVariant.name}` : ''}
                      </p>
                      <p className="mt-1 text-sm text-gray-500">{clinicService.service.category}</p>
                      {clinicService.priceFrom || clinicService.priceTo ? (
                        <p className="mt-2 text-sm text-blue-700">
                          Цена: от {clinicService.priceFrom ?? '—'} до {clinicService.priceTo ?? '—'} тг
                        </p>
                      ) : null}
                      {clinicService.notes ? (
                        <p className="mt-2 text-sm text-gray-600">{clinicService.notes}</p>
                      ) : null}
                    </div>
                  ))}
                </div>
              ) : (
                <p className="text-gray-500">Услуги пока не добавлены.</p>
              )}
            </div>
          </div>

          <div className="bg-gray-50 rounded-xl p-6">
            <h3 className="text-xl font-semibold text-gray-900 mb-3">Врачи клиники</h3>
            {clinic.dentists.length ? (
              <div className="space-y-4">
                {clinic.dentists.map((dentist) => (
                  <article key={dentist.id} className="rounded-lg bg-white p-4 shadow-sm">
                    <h4 className="font-semibold text-gray-900">{dentist.fullName}</h4>
                    {dentist.yearsOfExperience ? (
                      <p className="mt-1 text-sm text-gray-500">
                        Опыт: {dentist.yearsOfExperience} лет
                      </p>
                    ) : null}
                    {dentist.specializations.length ? (
                      <p className="mt-2 text-sm text-blue-700">
                        {dentist.specializations.map((specialization) => specialization.name).join(', ')}
                      </p>
                    ) : null}
                    <Button
                      variant="outline"
                      className="mt-3"
                      onClick={() => window.location.assign(`/dentists/${dentist.id}`)}
                    >
                      Профиль врача
                    </Button>
                  </article>
                ))}
              </div>
            ) : (
              <p className="text-gray-500">Врачи пока не указаны.</p>
            )}
          </div>
        </div>
      </section>
    </main>
  )
}
