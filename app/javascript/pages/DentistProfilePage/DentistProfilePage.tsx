import React from 'react'
import { Button } from '@shared/ui/Button'
import { useGetDentistQuery } from '@shared/api/generated/types'

interface DentistProfilePageProps {
  dentistId?: string
}

export const DentistProfilePage: React.FC<DentistProfilePageProps> = ({ dentistId }) => {
  const { data, error, isLoading } = useGetDentistQuery(
    { id: dentistId ?? '' },
    { skip: !dentistId }
  )

  if (!dentistId) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Не удалось определить врача.
        </div>
      </main>
    )
  }

  if (error) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить профиль врача.
        </div>
      </main>
    )
  }

  if (isLoading) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12 text-gray-500">
        Загрузка профиля врача...
      </main>
    )
  }

  const dentist = data?.dentist

  if (!dentist) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center text-gray-500">
          Врач не найден.
        </div>
      </main>
    )
  }

  return (
    <main className="max-w-5xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-blue-600 font-semibold">
            Профиль врача
          </p>
          <h2 className="mt-2 text-4xl font-bold text-gray-900">{dentist.fullName}</h2>
          {dentist.yearsOfExperience ? (
            <p className="mt-3 text-lg text-gray-600">Опыт работы: {dentist.yearsOfExperience} лет</p>
          ) : null}
        </div>

        <Button variant="outline" onClick={() => window.location.assign('/dentists')}>
          К списку врачей
        </Button>
      </div>

      <section className="bg-white rounded-xl shadow-md p-8">
        <div className="grid gap-8 lg:grid-cols-[2fr_1fr]">
          <div>
            <h3 className="text-xl font-semibold text-gray-900 mb-3">О враче</h3>
            <p className="text-gray-600 leading-7">
              {dentist.bio || 'Описание пока не добавлено.'}
            </p>

            <div className="mt-8">
              <h3 className="text-xl font-semibold text-gray-900 mb-3">Специализации</h3>
              <div className="flex flex-wrap gap-2">
                {dentist.specializations.map((specialization) => (
                  <span
                    key={specialization.id}
                    className="inline-flex rounded-full bg-blue-50 px-3 py-1 text-sm text-blue-700"
                  >
                    {specialization.name}
                  </span>
                ))}
              </div>
            </div>
          </div>

          <div className="bg-gray-50 rounded-xl p-6">
            <h3 className="text-xl font-semibold text-gray-900 mb-3">Где принимает</h3>
            {dentist.clinics.length ? (
              <div className="space-y-4">
                {dentist.clinics.map((clinic) => (
                  <article key={clinic.id} className="rounded-lg bg-white p-4 shadow-sm">
                    <h4 className="font-semibold text-gray-900">{clinic.name}</h4>
                    <p className="mt-1 text-sm text-gray-600">{clinic.city}</p>
                    <p className="mt-1 text-sm text-gray-500">{clinic.address}</p>
                    <p className="mt-2 text-sm text-gray-700">{clinic.phone}</p>
                    {clinic.description ? (
                      <p className="mt-2 text-sm text-gray-500">{clinic.description}</p>
                    ) : null}
                    <Button
                      variant="outline"
                      className="mt-3"
                      onClick={() => window.location.assign(`/clinics/${clinic.id}`)}
                    >
                      Профиль клиники
                    </Button>
                  </article>
                ))}
              </div>
            ) : (
              <p className="text-gray-500">Клиники пока не указаны.</p>
            )}
          </div>
        </div>
      </section>
    </main>
  )
}
