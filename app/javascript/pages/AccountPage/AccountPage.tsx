import { currentLocale, pickCopy } from '@shared/lib/i18n/copy'
import React from 'react'
import { useSearchParams } from 'react-router-dom'
import {
  useCreateClinicMutation,
  useGetCurrentUserQuery,
  useLogoutUserMutation,
  useGetIncomingAppointmentRequestsQuery,
  useGetMyAppointmentRequestsQuery,
  useGetMyClinicMembershipsQuery,
  useGetServicesQuery,
  useGetSpecializationsQuery,
  useRemoveClinicMembershipMutation,
  useRemoveClinicServiceMutation,
  useRespondClinicMembershipMutation,
  useUpdateAppointmentStatusMutation,
  useUpdateClinicMutation,
  useUpsertClinicServiceMutation,
  useUpsertDentistProfileMutation,
} from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import {
  type GetIncomingAppointmentRequestsQuery,
  type GetMyClinicMembershipsQuery,
  type GetMyAppointmentRequestsQuery,
} from '@shared/api/generated/types'

// The home page and profiles are rendered by Rails, not by this React app: a
// client-side navigate() there finds no route and leaves a blank page.
const DENTIST_LINKS = pickCopy({
  ru: { photo: 'Фото профиля', details: 'Образование, языки, WhatsApp', cases: 'Мои работы «до/после»' },
  kk: { photo: 'Профиль суреті', details: 'Білімі, тілдер, WhatsApp', cases: 'Менің жұмыстарым «дейін/кейін»' },
})

// The clinic form's WhatsApp field.
const CLINIC_WHATSAPP = pickCopy({
  ru: { label: 'WhatsApp', hint: 'Номер, на который пациенты могут написать. Без него кнопки «Написать в WhatsApp» не будет.' },
  kk: { label: 'WhatsApp', hint: 'Пациенттер жаза алатын нөмір. Онсыз «WhatsApp-қа жазу» батырмасы болмайды.' },
})

const localePath = (path: string): string => (currentLocale() === 'kk' ? `/kk${path}` : path)

const openPublicPage = (path: string) => {
  const prefix = currentLocale() === 'kk' ? '/kk' : ''
  window.location.assign(path === '/' ? prefix || '/' : `${prefix}${path}`)
}

const ACCOUNT_TABS = ['overview', 'patient', 'doctor', 'clinic'] as const
type AccountTab = (typeof ACCOUNT_TABS)[number]

export const AccountPage: React.FC = () => {
  const [searchParams, setSearchParams] = useSearchParams()
  const { data, error, isLoading } = useGetCurrentUserQuery()
  const { data: incomingAppointmentsData } = useGetIncomingAppointmentRequestsQuery()
  const { data: appointmentsData } = useGetMyAppointmentRequestsQuery()
  const { data: membershipsData } = useGetMyClinicMembershipsQuery()
  const { data: servicesData } = useGetServicesQuery()
  const { data: specializationsData } = useGetSpecializationsQuery()
  const [upsertDentistProfile, { isLoading: isSavingProfile }] = useUpsertDentistProfileMutation()
  const [createClinic, { isLoading: isCreatingClinic }] = useCreateClinicMutation()
  const [logoutUser, { isLoading: isLoggingOut }] = useLogoutUserMutation()
  const [updateClinic, { isLoading: isUpdatingClinic }] = useUpdateClinicMutation()
  const [upsertClinicService, { isLoading: isSavingClinicService }] = useUpsertClinicServiceMutation()
  const [removeClinicService, { isLoading: isRemovingClinicService }] = useRemoveClinicServiceMutation()
  const [respondClinicMembership, { isLoading: isRespondingMembership }] = useRespondClinicMembershipMutation()
  const [removeClinicMembership, { isLoading: isRemovingMembership }] = useRemoveClinicMembershipMutation()
  const [updateAppointmentStatus, { isLoading: isUpdatingAppointmentStatus }] = useUpdateAppointmentStatusMutation()
  const currentUser = data?.currentUser
  // Read from the address on the first render: starting at 'overview' let the
  // effect below write ?tab=overview over a link to ?tab=clinic before the tab
  // from the address was applied.
  const [activeTab, setActiveTab] = React.useState<AccountTab>(() => {
    const fromUrl = searchParams.get('tab')
    return ACCOUNT_TABS.includes(fromUrl as AccountTab) ? (fromUrl as AccountTab) : 'overview'
  })
  const [isEditingDentistProfile, setIsEditingDentistProfile] = React.useState(false)
  const [isCreatingClinicFormVisible, setIsCreatingClinicFormVisible] = React.useState(false)
  const [profileError, setProfileError] = React.useState<string | null>(null)
  const [clinicError, setClinicError] = React.useState<string | null>(null)
  const [membershipError, setMembershipError] = React.useState<string | null>(null)
  const [appointmentManagementError, setAppointmentManagementError] = React.useState<string | null>(null)
  const [editingClinicId, setEditingClinicId] = React.useState<string | null>(null)
  const [editingClinicServicesId, setEditingClinicServicesId] = React.useState<string | null>(null)
  const [clinicServiceError, setClinicServiceError] = React.useState<string | null>(null)
  const [bio, setBio] = React.useState('')
  const [yearsOfExperience, setYearsOfExperience] = React.useState('')
  const [specializationIds, setSpecializationIds] = React.useState<string[]>([])
  const [clinicForm, setClinicForm] = React.useState({
    name: '',
    description: '',
    city: '',
    address: '',
    phone: '',
    email: '',
    whatsapp: '',
  })
  const [clinicServiceForm, setClinicServiceForm] = React.useState({
    serviceVariantId: '',
    priceFrom: '',
    priceTo: '',
    notes: '',
  })

  React.useEffect(() => {
    if (!currentUser?.dentistProfile) return

    setBio(currentUser.dentistProfile.bio ?? '')
    setYearsOfExperience(currentUser.dentistProfile.yearsOfExperience?.toString() ?? '')
    setSpecializationIds(currentUser.dentistProfile.specializations.map((specialization) => specialization.id))
  }, [currentUser?.dentistProfile])

  const handleSpecializationToggle = React.useCallback((specializationId: string) => {
    setSpecializationIds((currentIds) => (
      currentIds.includes(specializationId)
        ? currentIds.filter((id) => id !== specializationId)
        : [...currentIds, specializationId]
    ))
  }, [])

  const handleSubmitDentistProfile = React.useCallback(async () => {
    setProfileError(null)

    try {
      const result = await upsertDentistProfile({
        input: {
          bio: bio || undefined,
          yearsOfExperience: yearsOfExperience ? Number(yearsOfExperience) : undefined,
          specializationIds,
        },
      }).unwrap()

      if (result.upsertDentistProfile?.errors?.length) {
        setProfileError(getMutationErrorMessages(result.upsertDentistProfile.errors))
        return
      }

      setIsEditingDentistProfile(false)
    } catch (submitError) {
      console.error('Dentist profile save error:', submitError)
      setProfileError('Не удалось сохранить профиль врача.')
    }
  }, [bio, specializationIds, upsertDentistProfile, yearsOfExperience])

  const handleClinicFormChange = React.useCallback((field: keyof typeof clinicForm) => (
    event: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>
  ) => {
    setClinicForm((current) => ({ ...current, [field]: event.target.value }))
  }, [])

  const handleClinicServiceFormChange = React.useCallback((field: keyof typeof clinicServiceForm) => (
    event: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>
  ) => {
    setClinicServiceForm((current) => ({ ...current, [field]: event.target.value }))
  }, [])

  const handleSubmitClinic = React.useCallback(async () => {
    setClinicError(null)

    try {
      const result = await createClinic({
        input: {
          name: clinicForm.name,
          description: clinicForm.description || undefined,
          city: clinicForm.city,
          address: clinicForm.address,
          phone: clinicForm.phone,
          email: clinicForm.email,
          whatsapp: clinicForm.whatsapp || undefined,
        },
      }).unwrap()

      if (result.createClinic?.errors?.length) {
        setClinicError(getMutationErrorMessages(result.createClinic.errors))
        return
      }

      setIsCreatingClinicFormVisible(false)
      setClinicForm({
        name: '',
        description: '',
        city: '',
        address: '',
        phone: '',
        email: '',
        whatsapp: '',
      })
    } catch (submitError) {
      console.error('Clinic create error:', submitError)
      setClinicError('Не удалось зарегистрировать клинику.')
    }
  }, [clinicForm, createClinic])

  const startEditingClinic = React.useCallback((clinic: NonNullable<typeof currentUser>['managedClinics'][number]) => {
    setClinicError(null)
    setEditingClinicId(clinic.id)
    setClinicForm({
      name: clinic.name,
      description: clinic.description ?? '',
      city: clinic.city,
      address: clinic.address,
      phone: clinic.phone,
      email: clinic.email,
      whatsapp: clinic.whatsapp ?? '',
    })
  }, [])

  const handleUpdateClinic = React.useCallback(async () => {
    if (!editingClinicId) return

    setClinicError(null)

    try {
      const result = await updateClinic({
        input: {
          id: editingClinicId,
          name: clinicForm.name,
          description: clinicForm.description || undefined,
          city: clinicForm.city,
          address: clinicForm.address,
          phone: clinicForm.phone,
          email: clinicForm.email,
          whatsapp: clinicForm.whatsapp,
        },
      }).unwrap()

      if (result.updateClinic?.errors?.length) {
        setClinicError(getMutationErrorMessages(result.updateClinic.errors))
        return
      }

      setEditingClinicId(null)
    } catch (submitError) {
      console.error('Clinic update error:', submitError)
      setClinicError('Не удалось обновить клинику.')
    }
  }, [clinicForm, editingClinicId, updateClinic])

  const startEditingClinicServices = React.useCallback((clinicId: string) => {
    setClinicServiceError(null)
    setEditingClinicServicesId((current) => (current === clinicId ? null : clinicId))
    setClinicServiceForm({
      serviceVariantId: '',
      priceFrom: '',
      priceTo: '',
      notes: '',
    })
  }, [])

  const handleSubmitClinicService = React.useCallback(async (clinicId: string) => {
    if (!clinicServiceForm.serviceVariantId) {
      setClinicServiceError('Выберите услугу.')
      return
    }

    setClinicServiceError(null)

    try {
      const result = await upsertClinicService({
        input: {
          clinicId,
          serviceVariantId: clinicServiceForm.serviceVariantId,
          priceFrom: clinicServiceForm.priceFrom ? Number(clinicServiceForm.priceFrom) : undefined,
          priceTo: clinicServiceForm.priceTo ? Number(clinicServiceForm.priceTo) : undefined,
          notes: clinicServiceForm.notes || undefined,
        },
      }).unwrap()

      if (result.upsertClinicService?.errors?.length) {
        setClinicServiceError(getMutationErrorMessages(result.upsertClinicService.errors))
        return
      }

      setClinicServiceForm({
        serviceVariantId: '',
        priceFrom: '',
        priceTo: '',
        notes: '',
      })
    } catch (submitError) {
      console.error('Clinic service save error:', submitError)
      setClinicServiceError('Не удалось сохранить услугу клиники.')
    }
  }, [clinicServiceForm, upsertClinicService])

  const handleRemoveClinicService = React.useCallback(async (id: string) => {
    setClinicServiceError(null)

    try {
      const result = await removeClinicService({ input: { id } }).unwrap()
      if (result.removeClinicService?.errors?.length) {
        setClinicServiceError(getMutationErrorMessages(result.removeClinicService.errors))
        return
      }
    } catch (submitError) {
      console.error('Clinic service remove error:', submitError)
      setClinicServiceError('Не удалось удалить услугу клиники.')
    }
  }, [removeClinicService])

  const handleRespondMembership = React.useCallback(async (id: string, approve: boolean) => {
    setMembershipError(null)

    try {
      const result = await respondClinicMembership({ input: { id, approve } }).unwrap()
      if (result.respondClinicMembership?.errors?.length) {
        setMembershipError(getMutationErrorMessages(result.respondClinicMembership.errors))
        return
      }
    } catch (submitError) {
      console.error('Clinic membership response error:', submitError)
      setMembershipError('Не удалось обновить заявку.')
    }
  }, [respondClinicMembership])

  const handleRemoveMembership = React.useCallback(async (id: string) => {
    setMembershipError(null)

    try {
      const result = await removeClinicMembership({ input: { id } }).unwrap()
      if (result.removeClinicMembership?.errors?.length) {
        setMembershipError(getMutationErrorMessages(result.removeClinicMembership.errors))
        return
      }
    } catch (submitError) {
      console.error('Clinic membership remove error:', submitError)
      setMembershipError('Не удалось удалить врача из клиники.')
    }
  }, [removeClinicMembership])

  const handleUpdateAppointmentStatus = React.useCallback(async (id: string, status: string) => {
    setAppointmentManagementError(null)

    try {
      const result = await updateAppointmentStatus({ input: { id, status } }).unwrap()
      if (result.updateAppointmentStatus?.errors?.length) {
        setAppointmentManagementError(getMutationErrorMessages(result.updateAppointmentStatus.errors))
      }
    } catch (submitError) {
      console.error('Appointment status update error:', submitError)
      setAppointmentManagementError('Не удалось обновить статус заявки.')
    }
  }, [updateAppointmentStatus])

  const memberships: GetMyClinicMembershipsQuery['myClinicMemberships'] = membershipsData?.myClinicMemberships ?? []
  const incomingAppointments: GetIncomingAppointmentRequestsQuery['incomingAppointmentRequests'] = incomingAppointmentsData?.incomingAppointmentRequests ?? []
  const appointments: GetMyAppointmentRequestsQuery['myAppointmentRequests'] = appointmentsData?.myAppointmentRequests ?? []
  const actionableMemberships = memberships.filter((membership) => {
    const dentistCanRespond = currentUser?.dentistProfile?.id === membership.dentistProfile.id && membership.status === 'pending_dentist'
    const clinicCanRespond = currentUser?.managedClinics.some((clinic) => clinic.id === membership.clinic.id) && membership.status === 'pending_clinic'
    return dentistCanRespond || clinicCanRespond
  })

  const availableTabs = React.useMemo<Array<{ id: AccountTab; label: string; description: string }>>(() => {
    const tabs: Array<{ id: AccountTab; label: string; description: string }> = [
      { id: 'overview', label: 'Обзор', description: 'Краткая сводка и быстрые действия' },
      { id: 'patient', label: 'Пациент', description: 'Мои заявки на прием' },
    ]

    // Always offered: these tabs are also where a dentist creates a profile
    // and a clinic registers itself («Клиникам» → «Зарегистрироваться самим»).
    tabs.push(
      currentUser?.dentistProfile || actionableMemberships.length
        ? { id: 'doctor', label: 'Врач', description: 'Профиль и связи с клиниками' }
        : { id: 'doctor', label: 'Врач', description: 'Создать профиль врача' },
    )
    tabs.push(
      (currentUser?.managedClinics.length ?? 0) || incomingAppointments.length
        ? { id: 'clinic', label: 'Клиника', description: 'Клиники, заявки и команда' }
        : { id: 'clinic', label: 'Клиника', description: 'Зарегистрировать клинику' },
    )

    return tabs
  }, [actionableMemberships.length, currentUser?.dentistProfile, currentUser?.managedClinics.length, incomingAppointments.length])

  // The open tab lives in the query string so a reload keeps it. Going through
  // the router rather than window.history keeps the two in sync.
  React.useEffect(() => {
    const tabFromUrl = searchParams.get('tab') as AccountTab | null
    const allowedIds = availableTabs.map((tab) => tab.id)

    if (tabFromUrl && allowedIds.includes(tabFromUrl)) {
      setActiveTab(tabFromUrl)
      return
    }

    setActiveTab((current) => (allowedIds.includes(current) ? current : 'overview'))
  }, [availableTabs, searchParams])

  React.useEffect(() => {
    if (searchParams.get('tab') === activeTab) return

    const next = new URLSearchParams(searchParams)
    next.set('tab', activeTab)
    setSearchParams(next, { replace: true })
  }, [activeTab, searchParams, setSearchParams])

  if (error) {
    return (
      <main className="max-w-6xl mx-auto px-4 py-12">
        <div className="bg-danger-tint border border-danger/30 rounded-xl p-6 text-danger">
          Не удалось загрузить данные аккаунта.
        </div>
      </main>
    )
  }

  if (isLoading) {
    return (
      <main className="max-w-6xl mx-auto px-4 py-12 text-ink-faint">
        Загрузка аккаунта...
      </main>
    )
  }

  if (!currentUser) {
    return (
      <main className="max-w-6xl mx-auto px-4 py-12">
        <div className="rounded-xl border border-line bg-surface p-8 text-center">
          <h2 className="text-2xl font-bold text-ink">Аккаунт недоступен</h2>
          <p className="mt-3 text-ink-soft">
            Войдите в систему, чтобы управлять профилем врача и клиниками.
          </p>
          <Button className="mt-6" onClick={() => openPublicPage('/')}>
            На главную
          </Button>
        </div>
      </main>
    )
  }

  const membershipActionsDisabled = isRespondingMembership || isRemovingMembership
  const appointmentActionsDisabled = isUpdatingAppointmentStatus
  const clinicServiceActionsDisabled = isSavingClinicService || isRemovingClinicService
  const clinicMemberships = memberships.filter((membership) => (
    currentUser.managedClinics.some((clinic) => clinic.id === membership.clinic.id)
  ))
  const clinicTeamByClinic = currentUser.managedClinics.map((clinic) => {
    const relatedMemberships = clinicMemberships.filter((membership) => membership.clinic.id === clinic.id)

    return {
      clinic,
      activeMembers: relatedMemberships.filter((membership) => membership.status === 'active'),
      pendingItems: relatedMemberships.filter((membership) => membership.status !== 'active'),
    }
  })

  const overviewCards = [
    {
      title: 'Мои заявки',
      value: appointments.length.toString(),
      description: 'Запросы на прием как пациента',
    },
    {
      title: 'Входящие заявки',
      value: incomingAppointments.length.toString(),
      description: 'Новые обращения в клиники и к врачу',
    },
    {
      title: 'Связи врач-клиника',
      value: actionableMemberships.length.toString(),
      description: 'Запросы и приглашения, которые ждут вашего ответа',
    },
    {
      title: 'Мои клиники',
      value: currentUser.managedClinics.length.toString(),
      description: 'Клиники под вашим управлением',
    },
  ]

  const renderPatientSection = () => (
    <section className="rounded-xl border border-line bg-surface p-8">
      <div className="flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h3 className="text-xl font-semibold text-ink">Заявки на прием</h3>
          <p className="mt-2 text-ink-soft">
            Здесь собраны ваши запросы на консультации и приемы у врачей.
          </p>
        </div>
      </div>

      {appointments.length ? (
        <div className="mt-6 space-y-4">
          {appointments.map((appointment) => (
            <article key={appointment.id} className="rounded-xl bg-sand p-4">
              <div className="flex items-start justify-between gap-4 flex-wrap">
                <div>
                  <h4 className="font-semibold text-ink">{appointment.dentistProfile.fullName}</h4>
                  <p className="mt-1 text-sm text-ink-soft">
                    {appointment.clinic.name} · {appointment.clinic.city}
                  </p>
                </div>
                <p className={`text-sm font-medium ${getAppointmentStatusColor(appointment.status)}`}>
                  {getAppointmentStatusLabel(appointment.status)}
                </p>
              </div>
              <p className="mt-3 text-sm text-ink-soft">
                Желаемое время: {new Date(appointment.requestedAt).toLocaleString('ru-RU')}
              </p>
              {appointment.comment ? (
                <p className="mt-2 text-sm text-ink-faint">{appointment.comment}</p>
              ) : null}
              <div className="mt-3 flex flex-wrap gap-2">
                {appointment.reviewable ? (
                  <a
                    href={`/appointments/${appointment.id}/review/new`}
                    className="inline-flex rounded-md border border-line bg-surface px-3 py-2 text-sm font-medium text-ink-soft hover:bg-sand"
                  >
                    Оставить отзыв
                  </a>
                ) : null}
                {appointment.cancellable ? (
                  <Button
                    variant="outline"
                    disabled={isUpdatingAppointmentStatus}
                    onClick={() => handleUpdateAppointmentStatus(appointment.id, 'cancelled')}
                  >
                    Отменить запись
                  </Button>
                ) : null}
              </div>
            </article>
          ))}
        </div>
      ) : (
        <p className="mt-6 text-ink-faint">У вас пока нет заявок на прием.</p>
      )}
    </section>
  )

  const renderDoctorSection = () => (
    <div className="space-y-8">
      <section className="rounded-xl border border-line bg-surface p-8">
        <div className="flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h3 className="text-xl font-semibold text-ink">Профиль врача</h3>
            <p className="mt-2 text-ink-soft">
              {currentUser.dentistProfile
                ? 'Ваш профессиональный профиль уже создан. Обычные изменения сохраняются без повторной модерации.'
                : 'Пока у вас нет профессионального профиля. Новый профиль отправляется на модерацию.'}
            </p>
          </div>
          <Button variant="outline" onClick={() => setIsEditingDentistProfile((value) => !value)}>
            {currentUser.dentistProfile ? 'Редактировать' : 'Создать'}
          </Button>
        </div>

        {isEditingDentistProfile ? (
          <div className="mt-6 space-y-4 rounded-xl border border-line p-4">
            {profileError ? (
              <div className="rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
                {profileError}
              </div>
            ) : null}

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Опыт работы</label>
              <Input
                type="number"
                min={0}
                value={yearsOfExperience}
                onChange={(event) => setYearsOfExperience(event.target.value)}
                placeholder="Например, 7"
                disabled={isSavingProfile}
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Описание</label>
              <textarea
                value={bio}
                onChange={(event) => setBio(event.target.value)}
                rows={5}
                disabled={isSavingProfile}
                className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm outline-hidden focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
                placeholder="Расскажите о своем опыте, подходе и специализации"
              />
            </div>

            <div>
              <p className="block text-sm font-medium text-ink-soft mb-2">Специализации</p>
              <div className="flex flex-wrap gap-2">
                {specializationsData?.specializations.map((specialization) => {
                  const active = specializationIds.includes(specialization.id)

                  return (
                    <button
                      key={specialization.id}
                      type="button"
                      disabled={isSavingProfile}
                      onClick={() => handleSpecializationToggle(specialization.id)}
                      className={[
                        'rounded-full px-3 py-1 text-sm transition-colors',
                        active ? 'bg-pine text-white' : 'bg-sand text-ink-soft',
                      ].join(' ')}
                    >
                      {specialization.name}
                    </button>
                  )
                })}
              </div>
            </div>

            <div className="flex gap-3">
              <Button onClick={handleSubmitDentistProfile} disabled={isSavingProfile}>
                {isSavingProfile ? 'Сохранение...' : 'Сохранить профиль'}
              </Button>
              <Button variant="outline" onClick={() => setIsEditingDentistProfile(false)} disabled={isSavingProfile}>
                Отмена
              </Button>
            </div>
          </div>
        ) : null}

        {currentUser.dentistProfile ? (
          <div className="mt-6 rounded-xl bg-sand p-4">
            <p className="text-sm text-ink-faint">Статус</p>
            <p className="text-lg font-medium text-ink">{getModerationStatusLabel(currentUser.dentistProfile.status)}</p>

            {currentUser.dentistProfile.yearsOfExperience ? (
              <p className="mt-3 text-ink-soft">
                Опыт: {currentUser.dentistProfile.yearsOfExperience} лет
              </p>
            ) : null}

            {currentUser.dentistProfile.specializations.length ? (
              <p className="mt-3 text-sm text-pine">
                {currentUser.dentistProfile.specializations.map((specialization) => specialization.name).join(', ')}
              </p>
            ) : null}

            {/* Server-rendered pages: a file upload that works without this app. */}
            <div className="mt-4 flex flex-wrap gap-3 text-sm font-semibold">
              <a href={localePath('/account/photo')} className="rounded-full bg-surface px-4 py-2 text-pine transition hover:text-pine-strong">
                {DENTIST_LINKS.photo}
              </a>
              <a href={localePath('/account/details')} className="rounded-full bg-surface px-4 py-2 text-pine transition hover:text-pine-strong">
                {DENTIST_LINKS.details}
              </a>
              <a href={localePath('/account/cases')} className="rounded-full bg-surface px-4 py-2 text-pine transition hover:text-pine-strong">
                {DENTIST_LINKS.cases}
              </a>
            </div>
          </div>
        ) : null}
      </section>

      <section className="rounded-xl border border-line bg-surface p-8">
        <div className="flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h3 className="text-xl font-semibold text-ink">Связи врач-клиника</h3>
            <p className="mt-2 text-ink-soft">
              Здесь видны заявки на присоединение и приглашения между врачами и клиниками.
            </p>
          </div>
        </div>

        {membershipError ? (
          <div className="mt-6 rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
            {membershipError}
          </div>
        ) : null}

        {actionableMemberships.length ? (
          <div className="mt-6 space-y-4">
            {actionableMemberships.map((membership) => {
              const dentistCanRespond = currentUser.dentistProfile?.id === membership.dentistProfile.id && membership.status === 'pending_dentist'
              const actionLabel = dentistCanRespond ? 'Приглашение от клиники' : 'Запрос врача в клинику'

              return (
                <article key={membership.id} className="rounded-xl bg-sand p-4">
                  <p className="text-sm text-ink-faint">{actionLabel}</p>
                  <h4 className="mt-1 font-semibold text-ink">
                    {membership.dentistProfile.fullName} ↔ {membership.clinic.name}
                  </h4>
                  <p className="mt-1 text-sm text-ink-soft">Статус: {getMembershipStatusLabel(membership.status)}</p>
                  <div className="mt-4 flex gap-3">
                    <Button disabled={membershipActionsDisabled} onClick={() => handleRespondMembership(membership.id, true)}>
                      Подтвердить
                    </Button>
                    <Button
                      variant="outline"
                      disabled={membershipActionsDisabled}
                      onClick={() => handleRespondMembership(membership.id, false)}
                    >
                      Отклонить
                    </Button>
                  </div>
                </article>
              )
            })}
          </div>
        ) : (
          <p className="mt-6 text-ink-faint">Нет заявок, требующих вашего ответа.</p>
        )}
      </section>
    </div>
  )

  const renderClinicSection = () => (
    <div className="space-y-8">
      <section className="rounded-xl border border-line bg-surface p-8">
        <div className="flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h3 className="text-xl font-semibold text-ink">Входящие заявки</h3>
            <p className="mt-2 text-ink-soft">
              Запросы пациентов, которые поступили в ваши клиники или к вашему профилю врача.
            </p>
          </div>
        </div>

        {appointmentManagementError ? (
          <div className="mt-6 rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
            {appointmentManagementError}
          </div>
        ) : null}

        {incomingAppointments.length ? (
          <div className="mt-6 space-y-4">
            {incomingAppointments.map((appointment) => (
              <article key={appointment.id} className="rounded-xl bg-sand p-4">
                <div className="flex items-start justify-between gap-4 flex-wrap">
                  <div>
                    <h4 className="font-semibold text-ink">{appointment.dentistProfile.fullName}</h4>
                    <p className="mt-1 text-sm text-ink-soft">
                      {appointment.clinic.name} · {appointment.clinic.city}
                    </p>
                    <p className="mt-2 text-sm text-ink-faint">
                      Пациент: {appointment.patientName ?? 'Имя не указано'}
                      {appointment.patientPhone ? ` · ${appointment.patientPhone}` : ''}
                      {appointment.patientTelegramUrl ? (
                        <>
                          {' · '}
                          <a href={appointment.patientTelegramUrl} className="font-medium text-pine hover:underline">
                            Написать в Telegram
                          </a>
                        </>
                      ) : null}
                    </p>
                  </div>
                  <p className={`text-sm font-medium ${getAppointmentStatusColor(appointment.status)}`}>
                    {getAppointmentStatusLabel(appointment.status)}
                  </p>
                </div>

                <p className="mt-3 text-sm text-ink-soft">
                  Желаемое время: {new Date(appointment.requestedAt).toLocaleString('ru-RU')}
                </p>
                {appointment.comment ? (
                  <p className="mt-2 text-sm text-ink-faint">{appointment.comment}</p>
                ) : null}

                <div className="mt-4 flex gap-3 flex-wrap">
                  {getAppointmentActions(appointment.status).map((action) => (
                    <Button
                      key={action.status}
                      variant={action.variant}
                      disabled={appointmentActionsDisabled}
                      onClick={() => handleUpdateAppointmentStatus(appointment.id, action.status)}
                    >
                      {action.label}
                    </Button>
                  ))}
                </div>
              </article>
            ))}
          </div>
        ) : (
          <p className="mt-6 text-ink-faint">Входящих заявок пока нет.</p>
        )}
      </section>

      <section className="rounded-xl border border-line bg-surface p-8">
        <div className="flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h3 className="text-xl font-semibold text-ink">Мои клиники</h3>
            <p className="mt-2 text-ink-soft">
              {currentUser.managedClinics.length
                ? 'Клиники, которыми вы управляете. Новые клиники сначала проходят модерацию.'
                : 'Пока у вас нет клиник в управлении. Новая клиника сначала проходит модерацию.'}
            </p>
          </div>
          <Button variant="outline" onClick={() => setIsCreatingClinicFormVisible((value) => !value)}>
            Зарегистрировать клинику
          </Button>
        </div>

        {membershipError && activeTab === 'clinic' ? (
          <div className="mt-6 rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
            {membershipError}
          </div>
        ) : null}

        {isCreatingClinicFormVisible ? (
          <div className="mt-6 space-y-4 rounded-xl border border-line p-4">
            {clinicError ? (
              <div className="rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
                {clinicError}
              </div>
            ) : null}

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Название клиники</label>
              <Input value={clinicForm.name} onChange={handleClinicFormChange('name')} disabled={isCreatingClinic} />
            </div>

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Город</label>
              <Input value={clinicForm.city} onChange={handleClinicFormChange('city')} disabled={isCreatingClinic} />
            </div>

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Адрес</label>
              <Input value={clinicForm.address} onChange={handleClinicFormChange('address')} disabled={isCreatingClinic} />
            </div>

            <div className="grid gap-4 md:grid-cols-2">
              <div>
                <label className="block text-sm font-medium text-ink-soft mb-2">Телефон</label>
                <Input value={clinicForm.phone} onChange={handleClinicFormChange('phone')} disabled={isCreatingClinic} />
              </div>
              <div>
                <label className="block text-sm font-medium text-ink-soft mb-2">Email</label>
                <Input type="email" value={clinicForm.email} onChange={handleClinicFormChange('email')} disabled={isCreatingClinic} />
              </div>
              <div className="md:col-span-2">
                <label className="block text-sm font-medium text-ink-soft mb-2">{CLINIC_WHATSAPP.label}</label>
                <Input type="tel" value={clinicForm.whatsapp} onChange={handleClinicFormChange('whatsapp')} disabled={isCreatingClinic} placeholder="+7 701 123 45 67" />
                <p className="mt-1 text-xs text-ink-faint">{CLINIC_WHATSAPP.hint}</p>
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium text-ink-soft mb-2">Описание</label>
              <textarea
                rows={4}
                value={clinicForm.description}
                onChange={handleClinicFormChange('description')}
                disabled={isCreatingClinic}
                className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm outline-hidden focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
              />
            </div>

            <div className="flex gap-3">
              <Button onClick={handleSubmitClinic} disabled={isCreatingClinic}>
                {isCreatingClinic ? 'Сохранение...' : 'Создать клинику'}
              </Button>
              <Button variant="outline" onClick={() => setIsCreatingClinicFormVisible(false)} disabled={isCreatingClinic}>
                Отмена
              </Button>
            </div>
          </div>
        ) : null}

        {currentUser.managedClinics.length ? (
          <div className="mt-6 space-y-4">
            {clinicTeamByClinic.map(({ clinic, activeMembers, pendingItems }) => (
              <article key={clinic.id} className="rounded-xl bg-sand p-4">
                <div className="flex items-start justify-between gap-4 flex-wrap">
                  <div>
                    <h4 className="font-semibold text-ink">{clinic.name}</h4>
                    <p className="mt-1 text-sm text-ink-soft">{clinic.city}</p>
                    <p className="mt-2 text-sm text-ink-faint">Статус: {getModerationStatusLabel(clinic.status)}</p>
                  </div>
                  <div className="flex gap-3 flex-wrap">
                    <Button variant="outline" onClick={() => startEditingClinic(clinic)}>
                      Редактировать
                    </Button>
                    <Button variant="outline" onClick={() => startEditingClinicServices(clinic.id)}>
                      Услуги
                    </Button>
                    <Button variant="outline" onClick={() => openPublicPage(`/clinic/${clinic.id}`)}>
                      Публичная страница
                    </Button>
                  </div>
                </div>

                {editingClinicId === clinic.id ? (
                  <div className="mt-4 space-y-4 rounded-xl border border-line bg-surface p-4">
                    {clinicError ? (
                      <div className="rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
                        {clinicError}
                      </div>
                    ) : null}

                    <div>
                      <label className="block text-sm font-medium text-ink-soft mb-2">Название клиники</label>
                      <Input value={clinicForm.name} onChange={handleClinicFormChange('name')} disabled={isUpdatingClinic} />
                    </div>

                    <div>
                      <label className="block text-sm font-medium text-ink-soft mb-2">Город</label>
                      <Input value={clinicForm.city} onChange={handleClinicFormChange('city')} disabled={isUpdatingClinic} />
                    </div>

                    <div>
                      <label className="block text-sm font-medium text-ink-soft mb-2">Адрес</label>
                      <Input value={clinicForm.address} onChange={handleClinicFormChange('address')} disabled={isUpdatingClinic} />
                    </div>

                    <div className="grid gap-4 md:grid-cols-2">
                      <div>
                        <label className="block text-sm font-medium text-ink-soft mb-2">Телефон</label>
                        <Input value={clinicForm.phone} onChange={handleClinicFormChange('phone')} disabled={isUpdatingClinic} />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-ink-soft mb-2">Email</label>
                        <Input type="email" value={clinicForm.email} onChange={handleClinicFormChange('email')} disabled={isUpdatingClinic} />
                      </div>
                      <div className="md:col-span-2">
                        <label className="block text-sm font-medium text-ink-soft mb-2">{CLINIC_WHATSAPP.label}</label>
                        <Input type="tel" value={clinicForm.whatsapp} onChange={handleClinicFormChange('whatsapp')} disabled={isUpdatingClinic} placeholder="+7 701 123 45 67" />
                        <p className="mt-1 text-xs text-ink-faint">{CLINIC_WHATSAPP.hint}</p>
                      </div>
                    </div>

                    <div>
                      <label className="block text-sm font-medium text-ink-soft mb-2">Описание</label>
                      <textarea
                        rows={4}
                        value={clinicForm.description}
                        onChange={handleClinicFormChange('description')}
                        disabled={isUpdatingClinic}
                        className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm outline-hidden focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
                      />
                    </div>

                    <div className="flex gap-3">
                      <Button onClick={handleUpdateClinic} disabled={isUpdatingClinic}>
                        {isUpdatingClinic ? 'Сохранение...' : 'Сохранить изменения'}
                      </Button>
                      <Button variant="outline" onClick={() => setEditingClinicId(null)} disabled={isUpdatingClinic}>
                        Отмена
                      </Button>
                    </div>
                  </div>
                ) : null}

                <div className="mt-4 rounded-xl bg-surface p-4">
                  <div className="flex items-center justify-between gap-3">
                    <h5 className="font-medium text-ink">Услуги клиники</h5>
                    <span className="text-sm text-ink-faint">{clinic.services.length}</span>
                  </div>

                  {clinicServiceError && editingClinicServicesId === clinic.id ? (
                    <div className="mt-3 rounded-lg bg-danger-tint px-4 py-3 text-sm text-danger">
                      {clinicServiceError}
                    </div>
                  ) : null}

                  {clinic.services.length ? (
                    <div className="mt-3 space-y-3">
                      {clinic.services.map((clinicService) => (
                        <div key={clinicService.id} className="rounded-md border border-line p-3">
                          <p className="font-medium text-ink">
                            {clinicService.service.name}
                            {clinicService.serviceVariant ? ` · ${clinicService.serviceVariant.name}` : ''}
                          </p>
                          {clinicService.priceFrom || clinicService.priceTo ? (
                            <p className="mt-1 text-sm text-pine">
                              Цена: {formatPriceRange(clinicService.priceFrom, clinicService.priceTo)}
                            </p>
                          ) : null}
                          {clinicService.notes ? (
                            <p className="mt-1 text-sm text-ink-faint">{clinicService.notes}</p>
                          ) : null}
                          <Button
                            variant="outline"
                            className="mt-3"
                            disabled={clinicServiceActionsDisabled}
                            onClick={() => handleRemoveClinicService(clinicService.id)}
                          >
                            Удалить услугу
                          </Button>
                        </div>
                      ))}
                    </div>
                  ) : (
                    <p className="mt-3 text-sm text-ink-faint">Пока нет добавленных услуг.</p>
                  )}

                  {editingClinicServicesId === clinic.id ? (
                    <div className="mt-4 space-y-4 rounded-lg border border-line p-4">
                      <div>
                        <label className="block text-sm font-medium text-ink-soft mb-2">Услуга</label>
                        <select
                          value={clinicServiceForm.serviceVariantId}
                          onChange={handleClinicServiceFormChange('serviceVariantId')}
                          disabled={clinicServiceActionsDisabled}
                          className="w-full rounded-md border border-line-strong bg-surface px-3 py-2 text-sm"
                        >
                          <option value="">Выберите услугу</option>
                          {servicesData?.services.flatMap((service) => (
                            service.serviceVariants.map((variant) => (
                              <option key={variant.id} value={variant.id}>
                                {service.name} · {variant.name}
                              </option>
                            ))
                          ))}
                        </select>
                      </div>

                      <div className="grid gap-4 md:grid-cols-2">
                        <div>
                          <label className="block text-sm font-medium text-ink-soft mb-2">Цена от</label>
                          <Input
                            type="number"
                            min={0}
                            value={clinicServiceForm.priceFrom}
                            onChange={handleClinicServiceFormChange('priceFrom')}
                            disabled={clinicServiceActionsDisabled}
                          />
                        </div>
                        <div>
                          <label className="block text-sm font-medium text-ink-soft mb-2">Цена до</label>
                          <Input
                            type="number"
                            min={0}
                            value={clinicServiceForm.priceTo}
                            onChange={handleClinicServiceFormChange('priceTo')}
                            disabled={clinicServiceActionsDisabled}
                          />
                        </div>
                      </div>

                      <div>
                        <label className="block text-sm font-medium text-ink-soft mb-2">Примечание</label>
                        <textarea
                          rows={3}
                          value={clinicServiceForm.notes}
                          onChange={handleClinicServiceFormChange('notes')}
                          disabled={clinicServiceActionsDisabled}
                          className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm outline-hidden focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
                        />
                      </div>

                      <div className="flex gap-3">
                        <Button onClick={() => handleSubmitClinicService(clinic.id)} disabled={clinicServiceActionsDisabled}>
                          {isSavingClinicService ? 'Сохранение...' : 'Добавить услугу'}
                        </Button>
                        <Button variant="outline" onClick={() => setEditingClinicServicesId(null)} disabled={clinicServiceActionsDisabled}>
                          Закрыть
                        </Button>
                      </div>
                    </div>
                  ) : null}
                </div>

                <div className="mt-4 grid gap-4 lg:grid-cols-2">
                  <div className="rounded-xl bg-surface p-4">
                    <div className="flex items-center justify-between gap-3">
                      <h5 className="font-medium text-ink">Команда клиники</h5>
                      <span className="text-sm text-ink-faint">{activeMembers.length}</span>
                    </div>
                    {activeMembers.length ? (
                      <div className="mt-3 space-y-3">
                        {activeMembers.map((membership) => (
                          <div key={membership.id} className="rounded-md border border-line p-3">
                            <p className="font-medium text-ink">{membership.dentistProfile.fullName}</p>
                            <p className="mt-1 text-sm text-ink-faint">Активный врач клиники</p>
                            <Button
                              variant="outline"
                              className="mt-3"
                              disabled={membershipActionsDisabled}
                              onClick={() => handleRemoveMembership(membership.id)}
                            >
                              Удалить из клиники
                            </Button>
                          </div>
                        ))}
                      </div>
                    ) : (
                      <p className="mt-3 text-sm text-ink-faint">Пока нет активных врачей в этой клинике.</p>
                    )}
                  </div>

                  <div className="rounded-xl bg-surface p-4">
                    <div className="flex items-center justify-between gap-3">
                      <h5 className="font-medium text-ink">Ожидают решения</h5>
                      <span className="text-sm text-ink-faint">{pendingItems.length}</span>
                    </div>
                    {pendingItems.length ? (
                      <div className="mt-3 space-y-3">
                        {pendingItems.map((membership) => (
                          <div key={membership.id} className="rounded-md border border-line p-3">
                            <p className="font-medium text-ink">{membership.dentistProfile.fullName}</p>
                            <p className="mt-1 text-sm text-ink-faint">
                              {membership.status === 'pending_clinic' ? 'Нужно решение клиники' : 'Ждем ответ врача'}
                            </p>
                            {/* The clinic answers here too, not only from the doctor tab. */}
                            {membership.status === 'pending_clinic' ? (
                              <div className="mt-3 flex flex-wrap gap-2">
                                <Button size="sm" disabled={membershipActionsDisabled} onClick={() => handleRespondMembership(membership.id, true)}>
                                  Подтвердить
                                </Button>
                                <Button
                                  size="sm"
                                  variant="outline"
                                  disabled={membershipActionsDisabled}
                                  onClick={() => handleRespondMembership(membership.id, false)}
                                >
                                  Отклонить
                                </Button>
                              </div>
                            ) : null}
                          </div>
                        ))}
                      </div>
                    ) : (
                      <p className="mt-3 text-sm text-ink-faint">Нет заявок или приглашений по этой клинике.</p>
                    )}
                  </div>
                </div>
              </article>
            ))}
          </div>
        ) : (
          <p className="mt-6 text-ink-faint">У вас пока нет клиник в управлении.</p>
        )}
      </section>
    </div>
  )

  const renderOverview = () => (
    <div className="space-y-8">
      <section className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
        {overviewCards.map((card) => (
          <article key={card.title} className="rounded-xl border border-line bg-surface p-6">
            <p className="text-sm uppercase tracking-[0.16em] text-ink-faint">{card.title}</p>
            <p className="mt-3 text-3xl font-bold text-ink">{card.value}</p>
            <p className="mt-2 text-sm text-ink-faint">{card.description}</p>
          </article>
        ))}
      </section>

      <section className="grid gap-6 lg:grid-cols-[1.1fr_0.9fr]">
        <div className="rounded-xl border border-line bg-surface p-8">
          <h3 className="text-xl font-semibold text-ink">Быстрые действия</h3>
          <div className="mt-6 grid gap-3 sm:grid-cols-2">
            <QuickActionCard
              title="Мои заявки"
              description="Посмотреть статус моих запросов на прием"
              onClick={() => setActiveTab('patient')}
            />
            {(currentUser.dentistProfile || actionableMemberships.length) ? (
              <QuickActionCard
                title="Профиль врача"
                description="Отредактировать профиль и ответить на приглашения"
                onClick={() => setActiveTab('doctor')}
              />
            ) : (
              <QuickActionCard
                title="Я врач"
                description="Создать профиль врача: он появится в каталоге после проверки"
                onClick={() => setActiveTab('doctor')}
              />
            )}
            {(currentUser.managedClinics.length || incomingAppointments.length) ? (
              <QuickActionCard
                title="Управление клиникой"
                description="Открыть входящие заявки и клиники"
                onClick={() => setActiveTab('clinic')}
              />
            ) : (
              <QuickActionCard
                title="Зарегистрировать клинику"
                description="Клиника появится в каталоге после проверки"
                onClick={() => setActiveTab('clinic')}
              />
            )}
            <QuickActionCard
              title="На главную"
              description="Вернуться в каталог и продолжить поиск"
              onClick={() => openPublicPage('/')}
            />
          </div>
        </div>

        <div className="rounded-xl border border-line bg-surface p-8">
          <h3 className="text-xl font-semibold text-ink">Ваши роли</h3>
          <div className="mt-6 flex flex-wrap gap-3">
            <RoleBadge label="Пациент" active />
            <RoleBadge label="Врач" active={Boolean(currentUser.dentistProfile)} />
            <RoleBadge label="Клиника" active={currentUser.managedClinics.length > 0} />
          </div>

          <div className="mt-6 space-y-3 text-sm text-ink-soft">
            {currentUser.telegramUsername ? <p>Telegram: @{currentUser.telegramUsername}</p> : null}
            {currentUser.phone ? <p>Телефон: {currentUser.phone}</p> : null}
            {currentUser.email ? <p>Email: {currentUser.email}</p> : null}
            {currentUser.dentistProfile ? (
              <p>Профиль врача: {getModerationStatusLabel(currentUser.dentistProfile.status).toLowerCase()}</p>
            ) : null}
            {currentUser.managedClinics.length ? (
              <p>Клиник в управлении: {currentUser.managedClinics.length}</p>
            ) : null}
          </div>
        </div>
      </section>
    </div>
  )

  return (
    <main className="max-w-6xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-pine font-semibold">
            Личный кабинет
          </p>
          <h2 className="mt-2 text-4xl font-bold text-ink">
            {currentUser.firstName} {currentUser.lastName ?? ''}
          </h2>
          <p className="mt-3 text-lg text-ink-soft">
            {[currentUser.telegramUsername && `@${currentUser.telegramUsername}`, currentUser.email, currentUser.phone]
              .filter(Boolean)
              .join(' · ')}
          </p>
        </div>

        <div className="flex flex-wrap gap-3">
          <Button variant="outline" onClick={() => openPublicPage('/')}>
            На главную
          </Button>
          {/* The header hides «Выйти» on a phone, so the account keeps one. */}
          <Button
            variant="ghost"
            disabled={isLoggingOut}
            onClick={async () => {
              await logoutUser().unwrap().catch(() => undefined)
              openPublicPage('/')
            }}
          >
            Выйти
          </Button>
        </div>
      </div>

      <section className="mb-8 rounded-xl border border-line bg-surface p-4">
        <div className="flex flex-wrap gap-3">
          {availableTabs.map((tab) => (
            <button
              key={tab.id}
              type="button"
              onClick={() => setActiveTab(tab.id)}
              className={[
                'rounded-xl px-4 py-3 text-left transition-colors',
                activeTab === tab.id ? 'bg-pine text-white' : 'bg-sand text-ink-soft hover:bg-line',
              ].join(' ')}
            >
              <p className="font-semibold">{tab.label}</p>
              <p className={`mt-1 text-sm ${activeTab === tab.id ? 'text-white/80' : 'text-ink-faint'}`}>
                {tab.description}
              </p>
            </button>
          ))}
        </div>
      </section>

      {activeTab === 'overview' ? renderOverview() : null}
      {activeTab === 'patient' ? renderPatientSection() : null}
      {activeTab === 'doctor' ? renderDoctorSection() : null}
      {activeTab === 'clinic' ? renderClinicSection() : null}
    </main>
  )
}

const QuickActionCard: React.FC<{ title: string; description: string; onClick: () => void }> = ({
  title,
  description,
  onClick,
}) => (
  <button
    type="button"
    onClick={onClick}
    className="rounded-xl border border-line p-4 text-left transition hover:border-pine/30 hover:bg-pine-tint"
  >
    <p className="font-semibold text-ink">{title}</p>
    <p className="mt-2 text-sm text-ink-faint">{description}</p>
  </button>
)

const RoleBadge: React.FC<{ label: string; active: boolean }> = ({ label, active }) => (
  <span
    className={[
      'rounded-full px-3 py-1 text-sm font-medium',
      active ? 'bg-pine-tint text-pine' : 'bg-sand text-ink-faint',
    ].join(' ')}
  >
    {label}
  </span>
)

// The way the site prints prices (PricesHelper#price_range): "8 000 ₸",
// "15 000 ₸ — 25 000 ₸", "до 25 000 ₸".
const money = (amount: number) => `${Math.round(amount).toLocaleString('ru-RU')} ₸`

function formatPriceRange(from?: number | null, to?: number | null): string {
  if (from != null && (to == null || to === from)) return money(from)
  if (from == null && to != null) return `до ${money(to)}`
  return `${money(from ?? 0)} — ${money(to ?? 0)}`
}

// A dentist profile or a clinic: what moderation decided.
function getModerationStatusLabel(status: string): string {
  switch (status) {
    case 'pending':
      return 'На проверке'
    case 'approved':
      return 'Одобрено'
    case 'rejected':
      return 'Отклонено'
    default:
      return status
  }
}

function getMembershipStatusLabel(status: string): string {
  switch (status) {
    case 'pending_clinic':
      return 'Ждёт решения клиники'
    case 'pending_dentist':
      return 'Ждёт ответа врача'
    case 'active':
      return 'Активна'
    case 'rejected':
      return 'Отклонена'
    default:
      return status
  }
}

function getAppointmentStatusLabel(status: string): string {
  switch (status) {
    case 'pending':
      return 'Ожидает решения'
    case 'confirmed':
      return 'Подтверждена'
    case 'rejected':
      return 'Отклонена'
    case 'cancelled':
      return 'Отменена'
    case 'completed':
      return 'Завершена'
    default:
      return status
  }
}

function getAppointmentStatusColor(status: string): string {
  switch (status) {
    case 'confirmed':
      return 'text-pine'
    case 'rejected':
    case 'cancelled':
      return 'text-danger'
    case 'completed':
      return 'text-ink-soft'
    default:
      return 'text-warn'
  }
}

function getAppointmentActions(status: string): Array<{ label: string; status: string; variant?: 'default' | 'outline' | 'secondary' | 'ghost' | 'link' | 'destructive' }> {
  switch (status) {
    case 'pending':
      return [
        { label: 'Подтвердить', status: 'confirmed' },
        { label: 'Отклонить', status: 'rejected', variant: 'outline' },
        { label: 'Отменить', status: 'cancelled', variant: 'outline' },
      ]
    case 'confirmed':
      return [
        { label: 'Завершить', status: 'completed' },
        { label: 'Отменить', status: 'cancelled', variant: 'outline' },
      ]
    default:
      return []
  }
}
