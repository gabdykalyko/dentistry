import React from 'react'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import {
  useCreateClinicMutation,
  useGetCurrentUserQuery,
  useGetSpecializationsQuery,
  useUpsertDentistProfileMutation,
} from '@shared/api/generated/types'

export const AccountPage: React.FC = () => {
  const { data, error, isLoading } = useGetCurrentUserQuery()
  const { data: specializationsData } = useGetSpecializationsQuery()
  const [upsertDentistProfile, { isLoading: isSavingProfile }] = useUpsertDentistProfileMutation()
  const [createClinic, { isLoading: isCreatingClinic }] = useCreateClinicMutation()
  const currentUser = data?.currentUser
  const [isEditingDentistProfile, setIsEditingDentistProfile] = React.useState(false)
  const [isCreatingClinicFormVisible, setIsCreatingClinicFormVisible] = React.useState(false)
  const [profileError, setProfileError] = React.useState<string | null>(null)
  const [clinicError, setClinicError] = React.useState<string | null>(null)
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
        setProfileError(result.upsertDentistProfile.errors.join(', '))
        return
      }

      window.location.reload()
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
        },
      }).unwrap()

      if (result.createClinic?.errors?.length) {
        setClinicError(result.createClinic.errors.join(', '))
        return
      }

      window.location.reload()
    } catch (submitError) {
      console.error('Clinic create error:', submitError)
      setClinicError('Не удалось зарегистрировать клинику.')
    }
  }, [clinicForm, createClinic])

  if (error) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-red-700">
          Не удалось загрузить данные аккаунта.
        </div>
      </main>
    )
  }

  if (isLoading) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12 text-gray-500">
        Загрузка аккаунта...
      </main>
    )
  }

  if (!currentUser) {
    return (
      <main className="max-w-5xl mx-auto px-4 py-12">
        <div className="bg-white rounded-xl shadow-md p-8 text-center">
          <h2 className="text-2xl font-bold text-gray-900">Аккаунт недоступен</h2>
          <p className="mt-3 text-gray-600">
            Войдите в систему, чтобы управлять профилем врача и клиниками.
          </p>
          <Button className="mt-6" onClick={() => window.location.assign('/')}>
            На главную
          </Button>
        </div>
      </main>
    )
  }

  return (
    <main className="max-w-5xl mx-auto px-4 py-12">
      <div className="flex items-start justify-between gap-6 flex-wrap mb-8">
        <div>
          <p className="text-sm uppercase tracking-[0.2em] text-blue-600 font-semibold">
            Личный кабинет
          </p>
          <h2 className="mt-2 text-4xl font-bold text-gray-900">
            {currentUser.firstName} {currentUser.lastName ?? ''}
          </h2>
          <p className="mt-3 text-lg text-gray-600">
            {currentUser.email} · {currentUser.phone}
          </p>
        </div>

        <Button variant="outline" onClick={() => window.location.assign('/')}>
          На главную
        </Button>
      </div>

      <div className="grid gap-8 lg:grid-cols-2">
        <section className="bg-white rounded-xl shadow-md p-8">
          <div className="flex items-center justify-between gap-4">
            <div>
              <h3 className="text-xl font-semibold text-gray-900">Профиль врача</h3>
              <p className="mt-2 text-gray-600">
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
            <div className="mt-6 space-y-4 rounded-lg border border-slate-200 p-4">
              {profileError ? (
                <div className="rounded-lg bg-red-50 px-4 py-3 text-sm text-red-700">
                  {profileError}
                </div>
              ) : null}

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">
                  Опыт работы
                </label>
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
                <label className="block text-sm font-medium text-gray-700 mb-2">
                  Описание
                </label>
                <textarea
                  value={bio}
                  onChange={(event) => setBio(event.target.value)}
                  rows={5}
                  disabled={isSavingProfile}
                  className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm shadow-xs outline-none focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
                  placeholder="Расскажите о своем опыте, подходе и специализации"
                />
              </div>

              <div>
                <p className="block text-sm font-medium text-gray-700 mb-2">
                  Специализации
                </p>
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
                          active ? 'bg-blue-600 text-white' : 'bg-slate-100 text-slate-700',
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
            <div className="mt-6 rounded-lg bg-slate-50 p-4">
              <p className="text-sm text-gray-500">Статус</p>
              <p className="text-lg font-medium text-gray-900">{currentUser.dentistProfile.status}</p>

              {currentUser.dentistProfile.yearsOfExperience ? (
                <p className="mt-3 text-gray-600">
                  Опыт: {currentUser.dentistProfile.yearsOfExperience} лет
                </p>
              ) : null}

              {currentUser.dentistProfile.specializations.length ? (
                <p className="mt-3 text-sm text-blue-700">
                  {currentUser.dentistProfile.specializations.map((specialization) => specialization.name).join(', ')}
                </p>
              ) : null}
            </div>
          ) : null}
        </section>

        <section className="bg-white rounded-xl shadow-md p-8">
          <div className="flex items-center justify-between gap-4">
            <div>
              <h3 className="text-xl font-semibold text-gray-900">Мои клиники</h3>
              <p className="mt-2 text-gray-600">
                {currentUser.managedClinics.length
                  ? 'Клиники, которыми вы управляете. Новые клиники сначала проходят модерацию.'
                  : 'Пока у вас нет клиник в управлении. Новая клиника сначала проходит модерацию.'}
              </p>
            </div>
            <Button variant="outline" onClick={() => setIsCreatingClinicFormVisible((value) => !value)}>
              Зарегистрировать клинику
            </Button>
          </div>

          {isCreatingClinicFormVisible ? (
            <div className="mt-6 space-y-4 rounded-lg border border-slate-200 p-4">
              {clinicError ? (
                <div className="rounded-lg bg-red-50 px-4 py-3 text-sm text-red-700">
                  {clinicError}
                </div>
              ) : null}

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">Название клиники</label>
                <Input
                  value={clinicForm.name}
                  onChange={handleClinicFormChange('name')}
                  disabled={isCreatingClinic}
                />
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">Город</label>
                <Input
                  value={clinicForm.city}
                  onChange={handleClinicFormChange('city')}
                  disabled={isCreatingClinic}
                />
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">Адрес</label>
                <Input
                  value={clinicForm.address}
                  onChange={handleClinicFormChange('address')}
                  disabled={isCreatingClinic}
                />
              </div>

              <div className="grid gap-4 md:grid-cols-2">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">Телефон</label>
                  <Input
                    value={clinicForm.phone}
                    onChange={handleClinicFormChange('phone')}
                    disabled={isCreatingClinic}
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">Email</label>
                  <Input
                    type="email"
                    value={clinicForm.email}
                    onChange={handleClinicFormChange('email')}
                    disabled={isCreatingClinic}
                  />
                </div>
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">Описание</label>
                <textarea
                  rows={4}
                  value={clinicForm.description}
                  onChange={handleClinicFormChange('description')}
                  disabled={isCreatingClinic}
                  className="w-full rounded-md border border-input bg-transparent px-3 py-2 text-sm shadow-xs outline-none focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]"
                />
              </div>

              <div className="flex gap-3">
                <Button onClick={handleSubmitClinic} disabled={isCreatingClinic}>
                  {isCreatingClinic ? 'Сохранение...' : 'Создать клинику'}
                </Button>
                <Button
                  variant="outline"
                  onClick={() => setIsCreatingClinicFormVisible(false)}
                  disabled={isCreatingClinic}
                >
                  Отмена
                </Button>
              </div>
            </div>
          ) : null}

          {currentUser.managedClinics.length ? (
            <div className="mt-6 space-y-4">
              {currentUser.managedClinics.map((clinic) => (
                <article key={clinic.id} className="rounded-lg bg-slate-50 p-4">
                  <h4 className="font-semibold text-gray-900">{clinic.name}</h4>
                  <p className="mt-1 text-sm text-gray-600">{clinic.city}</p>
                  <p className="mt-2 text-sm text-gray-500">Статус: {clinic.status}</p>
                  <Button
                    variant="outline"
                    className="mt-3"
                    onClick={() => window.location.assign(`/clinics/${clinic.id}`)}
                  >
                    Публичная страница
                  </Button>
                </article>
              ))}
            </div>
          ) : null}
        </section>
      </div>
    </main>
  )
}
