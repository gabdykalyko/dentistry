import React from 'react'
import {
  useCreateAppointmentRequestMutation,
  useGetCurrentUserQuery,
  useGetDentistQuery,
  useGetMyClinicMembershipsQuery,
  useInviteDentistToClinicMutation,
} from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { PhoneInput } from '@shared/ui/PhoneInput'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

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
  const [createAppointmentRequest, { isLoading: isRequestingAppointment }] = useCreateAppointmentRequestMutation()
  const [selectedClinicId, setSelectedClinicId] = React.useState<string>('')
  const [appointmentClinicId, setAppointmentClinicId] = React.useState<string>('')
  const [requestedAt, setRequestedAt] = React.useState('')
  const [appointmentComment, setAppointmentComment] = React.useState('')
  const [guestName, setGuestName] = React.useState('')
  const [guestPhone, setGuestPhone] = React.useState('')
  const [inviteError, setInviteError] = React.useState<string | null>(null)
  const [appointmentError, setAppointmentError] = React.useState<string | null>(null)
  const [appointmentSuccess, setAppointmentSuccess] = React.useState<string | null>(null)

  React.useEffect(() => {
    if (!selectedClinicId && managedClinics.length) {
      setSelectedClinicId(managedClinics[0].id)
    }
  }, [managedClinics, selectedClinicId])

  React.useEffect(() => {
    if (!appointmentClinicId && data?.dentist?.clinics.length) {
      setAppointmentClinicId(data.dentist.clinics[0].id)
    }
  }, [appointmentClinicId, data?.dentist?.clinics])

  React.useEffect(() => {
    if (!requestedAt) {
      setRequestedAt(buildDefaultRequestedAt())
    }
  }, [requestedAt])

  React.useEffect(() => {
    if (!currentUser) return

    const fullName = [currentUser.firstName, currentUser.lastName].filter(Boolean).join(' ').trim()
    if (fullName) {
      setGuestName(fullName)
    }
    if (currentUser.phone) {
      setGuestPhone(currentUser.phone)
    }
  }, [currentUser])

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

  const handleAppointmentRequest = React.useCallback(async () => {
    if (!dentistId || !appointmentClinicId || !requestedAt) return

    setAppointmentError(null)
    setAppointmentSuccess(null)

    try {
      const result = await createAppointmentRequest({
        input: {
          dentistProfileId: dentistId,
          clinicId: appointmentClinicId,
          requestedAt: new Date(requestedAt).toISOString(),
          comment: appointmentComment || undefined,
          patientName: currentUser ? undefined : guestName.trim() || undefined,
          patientPhone: currentUser ? undefined : guestPhone || undefined,
        },
      }).unwrap()

      if (result.createAppointmentRequest?.errors?.length) {
        setAppointmentError(getMutationErrorMessages(result.createAppointmentRequest.errors))
        return
      }

      setAppointmentComment('')
      if (!currentUser) {
        setGuestName('')
        setGuestPhone('')
      }
      setAppointmentSuccess(
        currentUser
          ? 'Заявка отправлена. Вы можете следить за ней в личном кабинете.'
          : 'Заявка отправлена. Клиника сможет связаться с вами по указанному телефону.'
      )
    } catch (submitError) {
      console.error('Appointment request error:', submitError)
      setAppointmentError('Не удалось отправить заявку на прием.')
    }
  }, [appointmentClinicId, appointmentComment, createAppointmentRequest, currentUser, dentistId, guestName, guestPhone, requestedAt])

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

      {appointmentError ? (
        <div className="mb-6 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          {appointmentError}
        </div>
      ) : null}

      {appointmentSuccess ? (
        <div className="mb-6 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-700">
          {appointmentSuccess}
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

            <div className="mt-8 rounded-xl border border-slate-200 p-6">
              <h3 className="text-xl font-semibold text-gray-900 mb-3">Запросить прием</h3>
              {dentist.clinics.length ? (
                <div className="space-y-4">
                  {!currentUser ? (
                    <div className="rounded-xl border border-sky-100 bg-sky-50 px-4 py-3 text-sm text-sky-800">
                      Можно отправить заявку без входа в аккаунт. Укажите имя и телефон,
                      и клиника свяжется с вами.
                    </div>
                  ) : null}

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Клиника
                    </label>
                    <select
                      value={appointmentClinicId}
                      onChange={(event) => setAppointmentClinicId(event.target.value)}
                      className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
                    >
                      {dentist.clinics.map((clinic) => (
                        <option key={clinic.id} value={clinic.id}>
                          {clinic.name} · {clinic.city}
                        </option>
                      ))}
                    </select>
                  </div>

                  {!currentUser ? (
                    <div className="grid gap-4 sm:grid-cols-2">
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">
                          Как к вам обращаться
                        </label>
                        <Input
                          value={guestName}
                          onChange={(event) => setGuestName(event.target.value)}
                          placeholder="Имя пациента"
                          className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
                        />
                      </div>

                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">
                          Телефон
                        </label>
                        <PhoneInput
                          value={guestPhone}
                          onChange={setGuestPhone}
                          className="h-10 w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
                        />
                      </div>
                    </div>
                  ) : null}

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Желаемая дата и время
                    </label>
                    <input
                      type="datetime-local"
                      value={requestedAt}
                      onChange={(event) => setRequestedAt(event.target.value)}
                      className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
                    />
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Комментарий
                    </label>
                    <textarea
                      value={appointmentComment}
                      onChange={(event) => setAppointmentComment(event.target.value)}
                      rows={4}
                      className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
                      placeholder="Опишите жалобу или цель визита"
                    />
                  </div>

                  <div className="flex gap-3 flex-wrap">
                    <Button
                      onClick={handleAppointmentRequest}
                      disabled={isRequestingAppointment || !appointmentClinicId || !requestedAt}
                    >
                      {isRequestingAppointment ? 'Отправка...' : 'Отправить заявку'}
                    </Button>
                    {currentUser ? (
                      <Button variant="outline" onClick={() => window.location.assign('/account')}>
                        Мои заявки
                      </Button>
                    ) : null}
                  </div>
                </div>
              ) : (
                <p className="text-gray-500">
                  У врача пока нет активных клиник, поэтому заявка на прием недоступна.
                </p>
              )}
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

function buildDefaultRequestedAt(): string {
  const date = new Date()
  date.setDate(date.getDate() + 1)
  date.setHours(10, 0, 0, 0)

  const timezoneOffset = date.getTimezoneOffset() * 60_000
  return new Date(date.getTime() - timezoneOffset).toISOString().slice(0, 16)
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
