import React from 'react'
import { useNavigate } from 'react-router-dom'
import {
  useGetCurrentUserQuery,
  useGetModerationQueueQuery,
  useReviewClinicMutation,
  useReviewDentistProfileMutation,
} from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'

export const ModerationPage: React.FC = () => {
  const navigate = useNavigate()
  const { data: currentUserData, isLoading: currentUserLoading } = useGetCurrentUserQuery()
  const currentUser = currentUserData?.currentUser
  const canModerate = currentUser?.role === 'admin' || currentUser?.role === 'moderator'

  const { data, error, isLoading } = useGetModerationQueueQuery(undefined, {
    skip: !canModerate,
  })
  const [reviewDentistProfile, { isLoading: isReviewingDentist }] = useReviewDentistProfileMutation()
  const [reviewClinic, { isLoading: isReviewingClinic }] = useReviewClinicMutation()

  const handleReviewDentist = React.useCallback(async (id: string, approve: boolean) => {
    await reviewDentistProfile({ input: { id, approve } }).unwrap()
  }, [reviewDentistProfile])

  const handleReviewClinic = React.useCallback(async (id: string, approve: boolean) => {
    await reviewClinic({ input: { id, approve } }).unwrap()
  }, [reviewClinic])

  if (currentUserLoading || (canModerate && isLoading)) {
    return <main className="max-w-6xl mx-auto px-4 py-12 text-gray-500">Загрузка модерации...</main>
  }

  if (!canModerate) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Доступ к модерации есть только у модераторов и администраторов.
        </div>
      </main>
    )
  }

  if (error) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить очередь модерации.
        </div>
      </main>
    )
  }

  const pendingDentists = data?.pendingDentistProfiles ?? []
  const approvedDentists = data?.approvedDentistProfiles ?? []
  const pendingClinics = data?.pendingClinics ?? []
  const approvedClinics = data?.approvedClinics ?? []
  const actionsDisabled = isReviewingDentist || isReviewingClinic

  return (
    <main className="max-w-6xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-blue-600 font-semibold">Модерация</p>
          <h2 className="mt-2 text-4xl font-bold text-gray-900">Очередь проверки</h2>
          <p className="mt-3 text-lg text-gray-600">
            Профили врачей и клиники появляются публично только после одобрения.
          </p>
        </div>
        <Button variant="outline" onClick={() => navigate('/account')}>
          В кабинет
        </Button>
      </div>

      <div className="grid gap-8 lg:grid-cols-2">
        <section className="bg-white rounded-xl shadow-md p-8">
          <div className="flex items-center justify-between mb-6">
            <h3 className="text-xl font-semibold text-gray-900">Врачи</h3>
            <span className="text-sm text-gray-500">{pendingDentists.length} на проверке</span>
          </div>
          {pendingDentists.length ? (
            <div className="space-y-4">
              {pendingDentists.map((dentist) => (
                <article key={dentist.id} className="rounded-lg bg-slate-50 p-4">
                  <h4 className="font-semibold text-gray-900">{dentist.fullName}</h4>
                  {dentist.yearsOfExperience ? (
                    <p className="mt-1 text-sm text-gray-600">Опыт: {dentist.yearsOfExperience} лет</p>
                  ) : null}
                  {dentist.bio ? <p className="mt-2 text-sm text-gray-600">{dentist.bio}</p> : null}
                  {dentist.specializations.length ? (
                    <p className="mt-2 text-sm text-blue-700">
                      {dentist.specializations.map((specialization) => specialization.name).join(', ')}
                    </p>
                  ) : null}
                  <div className="mt-4 flex gap-3">
                    <Button disabled={actionsDisabled} onClick={() => handleReviewDentist(dentist.id, true)}>
                      Одобрить
                    </Button>
                    <Button variant="outline" disabled={actionsDisabled} onClick={() => handleReviewDentist(dentist.id, false)}>
                      Отклонить
                    </Button>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <p className="text-gray-500">Нет профилей врачей на проверке.</p>
          )}

          <div className="mt-8 border-t border-slate-200 pt-6">
            <div className="flex items-center justify-between mb-6">
              <h4 className="text-lg font-semibold text-gray-900">Публичные врачи</h4>
              <span className="text-sm text-gray-500">{approvedDentists.length} опубликовано</span>
            </div>
            {approvedDentists.length ? (
              <div className="space-y-4">
                {approvedDentists.map((dentist) => (
                  <article key={dentist.id} className="rounded-lg bg-slate-50 p-4">
                    <h5 className="font-semibold text-gray-900">{dentist.fullName}</h5>
                    {dentist.yearsOfExperience ? (
                      <p className="mt-1 text-sm text-gray-600">Опыт: {dentist.yearsOfExperience} лет</p>
                    ) : null}
                    {dentist.bio ? <p className="mt-2 text-sm text-gray-600">{dentist.bio}</p> : null}
                    {dentist.specializations.length ? (
                      <p className="mt-2 text-sm text-blue-700">
                        {dentist.specializations.map((specialization) => specialization.name).join(', ')}
                      </p>
                    ) : null}
                    <div className="mt-4 flex gap-3">
                      <Button
                        variant="outline"
                        disabled={actionsDisabled}
                        onClick={() => handleReviewDentist(dentist.id, false)}
                      >
                        Скрыть из каталога
                      </Button>
                    </div>
                  </article>
                ))}
              </div>
            ) : (
              <p className="text-gray-500">Сейчас нет опубликованных врачей.</p>
            )}
          </div>
        </section>

        <section className="bg-white rounded-xl shadow-md p-8">
          <div className="flex items-center justify-between mb-6">
            <h3 className="text-xl font-semibold text-gray-900">Клиники</h3>
            <span className="text-sm text-gray-500">{pendingClinics.length} на проверке</span>
          </div>
          {pendingClinics.length ? (
            <div className="space-y-4">
              {pendingClinics.map((clinic) => (
                <article key={clinic.id} className="rounded-lg bg-slate-50 p-4">
                  <h4 className="font-semibold text-gray-900">{clinic.name}</h4>
                  <p className="mt-1 text-sm text-gray-600">{clinic.city}, {clinic.address}</p>
                  <p className="mt-2 text-sm text-gray-600">{clinic.phone} · {clinic.email}</p>
                  {clinic.description ? <p className="mt-2 text-sm text-gray-600">{clinic.description}</p> : null}
                  {clinic.branchNames.length ? (
                    <p className="mt-2 text-sm text-slate-500">Филиалы: {clinic.branchNames.join(', ')}</p>
                  ) : null}
                  <div className="mt-4 flex gap-3">
                    <Button disabled={actionsDisabled} onClick={() => handleReviewClinic(clinic.id, true)}>
                      Одобрить
                    </Button>
                    <Button variant="outline" disabled={actionsDisabled} onClick={() => handleReviewClinic(clinic.id, false)}>
                      Отклонить
                    </Button>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <p className="text-gray-500">Нет клиник на проверке.</p>
          )}

          <div className="mt-8 border-t border-slate-200 pt-6">
            <div className="flex items-center justify-between mb-6">
              <h4 className="text-lg font-semibold text-gray-900">Публичные клиники</h4>
              <span className="text-sm text-gray-500">{approvedClinics.length} опубликовано</span>
            </div>
            {approvedClinics.length ? (
              <div className="space-y-4">
                {approvedClinics.map((clinic) => (
                  <article key={clinic.id} className="rounded-lg bg-slate-50 p-4">
                    <h5 className="font-semibold text-gray-900">{clinic.name}</h5>
                    <p className="mt-1 text-sm text-gray-600">{clinic.city}, {clinic.address}</p>
                    <p className="mt-2 text-sm text-gray-600">{clinic.phone} · {clinic.email}</p>
                    {clinic.description ? <p className="mt-2 text-sm text-gray-600">{clinic.description}</p> : null}
                    {clinic.branchNames.length ? (
                      <p className="mt-2 text-sm text-slate-500">Филиалы: {clinic.branchNames.join(', ')}</p>
                    ) : null}
                    <div className="mt-4 flex gap-3">
                      <Button
                        variant="outline"
                        disabled={actionsDisabled}
                        onClick={() => handleReviewClinic(clinic.id, false)}
                      >
                        Скрыть из каталога
                      </Button>
                    </div>
                  </article>
                ))}
              </div>
            ) : (
              <p className="text-gray-500">Сейчас нет опубликованных клиник.</p>
            )}
          </div>
        </section>
      </div>
    </main>
  )
}
