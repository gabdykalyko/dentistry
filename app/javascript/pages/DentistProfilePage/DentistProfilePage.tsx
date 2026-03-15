import React from 'react'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import {
  useGetCurrentUserQuery,
  useGetDentistQuery,
  useGetMyClinicMembershipsQuery,
  useInviteDentistToClinicMutation,
} from '@shared/api/generated/types'

interface DentistProfilePageProps {
  dentistId?: string
}

export const DentistProfilePage: React.FC<DentistProfilePageProps> = ({ dentistId }) => {
  const { data: currentUserData } = useGetCurrentUserQuery()
  const currentUser = currentUserData?.currentUser
  const managedClinics = currentUser?.managedClinics ?? []
  const { data: membershipsData } = useGetMyClinicMembershipsQuery(undefined, {
    skip: !managedClinics.length,
  })
  const { data, error, isLoading } = useGetDentistQuery(
    { id: dentistId ?? '' },
    { skip: !dentistId }
  )
  const [inviteDentistToClinic, { isLoading: isInviting }] = useInviteDentistToClinicMutation()
  const [selectedClinicId, setSelectedClinicId] = React.useState<string>('')
  const [inviteError, setInviteError] = React.useState<string | null>(null)

  React.useEffect(() => {
    if (!selectedClinicId && managedClinics.length) {
      setSelectedClinicId(managedClinics[0].id)
    }
  }, [managedClinics, selectedClinicId])

  const handleInvite = React.useCallback(async () => {
    if (!dentistId || !selectedClinicId) return
    setInviteError(null)

    try {
      const result = await inviteDentistToClinic({
        input: { clinicId: selectedClinicId, dentistProfileId: dentistId },
      }).unwrap()

      if (result.inviteDentistToClinic?.errors?.length) {
        setInviteError(getMutationErrorMessages(result.inviteDentistToClinic.errors))
        return
      }

      window.location.assign('/account')
    } catch (submitError) {
      console.error('Clinic invite error:', submitError)
      setInviteError('Не удалось пригласить врача в клинику.')
    }
  }, [dentistId, inviteDentistToClinic, selectedClinicId])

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

  const existingMembership = membershipsData?.myClinicMemberships.find((membership) => (
    membership.clinic.id === selectedClinicId && membership.dentistProfile.id === dentist.id
  ))
  const inviteState = getInviteState(existingMembership?.status)
  const inviteButtonLabel = isInviting ? 'Отправка...' : inviteState.buttonLabel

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

        <div className="flex gap-3 flex-wrap">
          {managedClinics.length ? (
            <>
              <select
                value={selectedClinicId}
                onChange={(event) => setSelectedClinicId(event.target.value)}
                className="rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
              >
                {managedClinics.map((clinic) => (
                  <option key={clinic.id} value={clinic.id}>
                    Пригласить от {clinic.name}
                  </option>
                ))}
              </select>
              <Button onClick={handleInvite} disabled={isInviting || !selectedClinicId || inviteState.disabled}>
                {inviteButtonLabel}
              </Button>
            </>
          ) : null}
          <Button variant="outline" onClick={() => window.location.assign('/dentists')}>
            К списку врачей
          </Button>
        </div>
      </div>

      {inviteError ? (
        <div className="mb-6 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          {inviteError}
        </div>
      ) : null}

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

function getInviteState(status?: string): { buttonLabel: string; disabled: boolean } {
  switch (status) {
    case 'active':
      return {
        buttonLabel: 'Уже работает в клинике',
        disabled: true,
      }
    case 'pending_dentist':
      return {
        buttonLabel: 'Приглашение отправлено',
        disabled: true,
      }
    case 'pending_clinic':
      return {
        buttonLabel: 'Ожидает решения клиники',
        disabled: true,
      }
    default:
      return {
        buttonLabel: 'Пригласить в клинику',
        disabled: false,
      }
  }
}
