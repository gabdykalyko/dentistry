import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import {
  useConfirmPhoneVerificationMutation,
  useCreateAppointmentRequestMutation,
  useGetAvailableSlotsQuery,
  useRequestPhoneVerificationMutation,
} from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { PhoneInput } from '@shared/ui/PhoneInput'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, intlLocale } from '@shared/lib/i18n/copy'

interface Clinic {
  id: string
  name: string
  city: string
}

interface BookingFormProps {
  dentistProfileId: string
  clinics: Clinic[]
  signedIn: boolean
  // null from the server for a guest: a default parameter does not catch it.
  patientName?: string | null
  patientPhone?: string | null
}

// Free days shown before "Ещё даты".
const DAYS_SHOWN = 6

const formatDay = (date: string): string =>
  new Date(date).toLocaleDateString(intlLocale(), { weekday: 'short', day: 'numeric', month: 'short' })

const formatTime = (time: string): string =>
  new Date(time).toLocaleTimeString(intlLocale(), { hour: '2-digit', minute: '2-digit' })

const buildDefaultRequestedAt = (): string => {
  const date = new Date()
  date.setDate(date.getDate() + 1)
  date.setHours(10, 0, 0, 0)

  const pad = (value: number) => String(value).padStart(2, '0')

  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`
}

const COPY = pickCopy({
  ru: {
    noClinics: 'У врача пока нет активных клиник, поэтому заявку отправить нельзя.',
    guestHint: 'Можно отправить заявку без входа в аккаунт: подтвердите телефон кодом, и клиника свяжется с вами.',
    clinic: 'Клиника',
    name: 'Как к вам обращаться',
    namePlaceholder: 'Имя пациента',
    phone: 'Телефон',
    confirmHint: 'Телефон нужно подтвердить: мы отправим на него одноразовый код.',
    getCode: 'Получить код',
    resendCode: 'Отправить код снова',
    sending: 'Отправка…',
    code: 'Код из сообщения',
    checking: 'Проверка…',
    confirm: 'Подтвердить',
    when: 'Когда',
    moreDays: 'Ещё даты',
    desiredTime: 'Желаемое время',
    loadingSlots: 'Проверяем свободное время…',
    noSchedule: 'Клиника не публикует расписание, поэтому укажите удобное время — она подтвердит или предложит другое.',
    comment: 'Комментарий',
    commentPlaceholder: 'Что беспокоит',
    submit: 'Отправить заявку',
    codeSent: 'Код отправлен. Введите его ниже.',
    phoneConfirmed: 'Телефон подтверждён.',
    doneSignedIn: 'Заявка отправлена. Следите за ней в личном кабинете.',
    doneGuest: 'Заявка отправлена. Клиника свяжется с вами по указанному телефону. Посмотреть или отменить запись можно на странице «Мои записи».',
    failedCode: 'Не удалось отправить код.',
    failedConfirm: 'Не удалось подтвердить код.',
    failedSubmit: 'Не удалось отправить заявку на приём.',
  },
  kk: {
    noClinics: 'Дәрігердің белсенді клиникалары әзірге жоқ, сондықтан өтінім жіберу мүмкін емес.',
    guestHint: 'Аккаунтқа кірмей-ақ өтінім жіберуге болады: телефонды кодпен растаңыз, клиника сізбен хабарласады.',
    clinic: 'Клиника',
    name: 'Сізге қалай жүгінейік',
    namePlaceholder: 'Пациенттің аты',
    phone: 'Телефон',
    confirmHint: 'Телефонды растау керек: оған біржолғы код жібереміз.',
    getCode: 'Кодты алу',
    resendCode: 'Кодты қайта жіберу',
    sending: 'Жіберілуде…',
    code: 'Хабарламадағы код',
    checking: 'Тексерілуде…',
    confirm: 'Растау',
    when: 'Қашан',
    moreDays: 'Басқа күндер',
    desiredTime: 'Қалаған уақыт',
    loadingSlots: 'Бос уақыт тексерілуде…',
    noSchedule: 'Клиника кестесін жарияламайды, сондықтан ыңғайлы уақытты көрсетіңіз — ол растайды немесе басқасын ұсынады.',
    comment: 'Пікір',
    commentPlaceholder: 'Не мазалайды',
    submit: 'Өтінім жіберу',
    codeSent: 'Код жіберілді. Оны төменге енгізіңіз.',
    phoneConfirmed: 'Телефон расталды.',
    doneSignedIn: 'Өтінім жіберілді. Оны жеке кабинетте қадағалаңыз.',
    doneGuest: 'Өтінім жіберілді. Клиника көрсетілген телефон арқылы хабарласады. Жазбаны «Менің жазбаларым» бетінен көруге немесе болдырмауға болады.',
    failedCode: 'Кодты жіберу мүмкін болмады.',
    failedConfirm: 'Кодты растау мүмкін болмады.',
    failedSubmit: 'Қабылдауға өтінім жіберу мүмкін болмады.',
  },
})

// The only genuinely interactive part of a dentist profile. A guest has to
// confirm the phone with a one-time code before the request is accepted, so the
// form walks through that first.
export const BookingForm: React.FC<BookingFormProps> = ({
  dentistProfileId,
  clinics,
  signedIn,
  patientName = '',
  patientPhone = '',
}) => {
  const [clinicId, setClinicId] = React.useState(clinics[0]?.id ?? '')
  const [requestedAt, setRequestedAt] = React.useState(buildDefaultRequestedAt)
  const [selectedDate, setSelectedDate] = React.useState('')
  // The first week of free days, the rest a click away: fourteen date chips
  // pushed the times and the contacts off the screen.
  const [allDays, setAllDays] = React.useState(false)
  const [comment, setComment] = React.useState('')
  const [name, setName] = React.useState(patientName ?? '')
  const [phone, setPhone] = React.useState(patientPhone ?? '')
  const [code, setCode] = React.useState('')
  const [codeSent, setCodeSent] = React.useState(false)
  const [phoneConfirmed, setPhoneConfirmed] = React.useState(signedIn)
  const [error, setError] = React.useState<string | null>(null)
  const [notice, setNotice] = React.useState<string | null>(null)
  const [success, setSuccess] = React.useState<string | null>(null)

  // Free times for this dentist at the chosen clinic. When the clinic has no
  // schedule on file the list is empty and the form asks for a time instead,
  // which is how the product worked before schedules existed.
  const { data: slotsData, isFetching: isLoadingSlots } = useGetAvailableSlotsQuery(
    { dentistProfileId, clinicId },
    { skip: !clinicId }
  )
  const days = slotsData?.availableSlots ?? []
  const hasSchedule = days.length > 0
  const activeDay = days.find((day) => day.date === selectedDate) ?? days[0]

  React.useEffect(() => {
    if (!activeDay || selectedDate === activeDay.date) return
    setSelectedDate(activeDay.date)
  }, [activeDay, selectedDate])

  React.useEffect(() => {
    if (!hasSchedule) return
    const first = activeDay?.times[0]
    if (first && !activeDay?.times.includes(requestedAt)) setRequestedAt(first)
  }, [activeDay, hasSchedule, requestedAt])

  const [requestCode, { isLoading: isSendingCode }] = useRequestPhoneVerificationMutation()
  const [confirmCode, { isLoading: isConfirmingCode }] = useConfirmPhoneVerificationMutation()
  const [createAppointment, { isLoading: isSubmitting }] = useCreateAppointmentRequestMutation()

  const handleRequestCode = async () => {
    setError(null)
    setNotice(null)

    try {
      const result = await requestCode({ input: { phone } }).unwrap()
      const errors = result.requestPhoneVerification?.errors ?? []

      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      setCodeSent(true)
      setNotice(COPY.codeSent)
    } catch {
      setError(COPY.failedCode)
    }
  }

  const handleConfirmCode = async () => {
    setError(null)
    setNotice(null)

    try {
      const result = await confirmCode({ input: { phone, code } }).unwrap()
      const errors = result.confirmPhoneVerification?.errors ?? []

      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      setPhoneConfirmed(true)
      setNotice(COPY.phoneConfirmed)
    } catch {
      setError(COPY.failedConfirm)
    }
  }

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)
    setSuccess(null)

    try {
      const result = await createAppointment({
        input: {
          dentistProfileId,
          clinicId,
          requestedAt: new Date(requestedAt).toISOString(),
          comment: comment || undefined,
          patientName: signedIn ? undefined : name.trim() || undefined,
          patientPhone: signedIn ? undefined : phone || undefined,
        },
      }).unwrap()

      const errors = result.createAppointmentRequest?.errors ?? []
      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      setComment('')
      setCode('')
      setCodeSent(false)
      if (!signedIn) setPhoneConfirmed(false)
      setSuccess(signedIn
        ? COPY.doneSignedIn
        : COPY.doneGuest)
    } catch {
      setError(COPY.failedSubmit)
    }
  }

  if (!clinics.length) {
    return (
      <p className="text-sm text-ink-faint">
        {COPY.noClinics}
      </p>
    )
  }

  return (
    <form className="space-y-4" onSubmit={handleSubmit}>
      {clinics.length > 1 ? (
        <div>
          <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.clinic}</label>
          <select
            value={clinicId}
            onChange={(event) => setClinicId(event.target.value)}
            className="w-full rounded-md border border-line-strong bg-white px-3 py-2 text-sm"
          >
            {clinics.map((clinic) => (
              <option key={clinic.id} value={clinic.id}>
                {clinic.name} · {clinic.city}
              </option>
            ))}
          </select>
        </div>
      ) : null}

      {hasSchedule ? (
        <div>
          <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.when}</label>

          <div className="flex flex-wrap gap-2">
            {(allDays ? days : days.slice(0, DAYS_SHOWN)).map((day) => (
              <button
                key={day.date}
                type="button"
                onClick={() => setSelectedDate(day.date)}
                className={`rounded-xl border px-3 py-2 text-sm transition ${
                  day.date === activeDay?.date
                    ? 'border-line-strong bg-pine-tint text-pine-strong'
                    : 'border-line text-ink-soft hover:bg-sand'
                }`}
              >
                {formatDay(day.date)}
              </button>
            ))}
            {!allDays && days.length > DAYS_SHOWN ? (
              <button
                type="button"
                onClick={() => setAllDays(true)}
                className="rounded-xl px-3 py-2 text-sm font-medium text-pine transition hover:text-pine-strong"
              >
                {COPY.moreDays}
              </button>
            ) : null}
          </div>

          <div className="mt-3 flex flex-wrap gap-2">
            {activeDay?.times.map((time) => (
              <button
                key={time}
                type="button"
                onClick={() => setRequestedAt(time)}
                className={`rounded-lg border px-3 py-2 text-sm transition ${
                  time === requestedAt
                    ? 'border-pine bg-pine-tint font-medium text-pine-strong'
                    : 'border-line text-ink-soft hover:bg-sand'
                }`}
              >
                {formatTime(time)}
              </button>
            ))}
          </div>
        </div>
      ) : (
        <div>
          <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.desiredTime}</label>
          <input
            type="datetime-local"
            value={requestedAt}
            onChange={(event) => setRequestedAt(event.target.value)}
            className="w-full rounded-md border border-line-strong bg-white px-3 py-2 text-sm"
          />
          <p className="mt-2 text-sm text-ink-faint">
            {isLoadingSlots
              ? COPY.loadingSlots
              : COPY.noSchedule}
          </p>
        </div>
      )}

      {/* Time first, as on a listing card; who is coming, and the code, after. */}
      {!signedIn ? (
        <p className="rounded-xl border border-line bg-pine-tint px-4 py-3 text-sm text-pine-strong">
          {COPY.guestHint}
        </p>
      ) : null}

      {!signedIn ? (
        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.name}</label>
            <Input value={name} onChange={(event) => setName(event.target.value)} placeholder={COPY.namePlaceholder} />
          </div>
          <div>
            <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.phone}</label>
            <PhoneInput
              value={phone}
              onChange={(value) => {
                setPhone(value)
                setPhoneConfirmed(false)
                setCodeSent(false)
              }}
            />
          </div>
        </div>
      ) : null}

      {!signedIn && !phoneConfirmed ? (
        <div className="rounded-xl border border-line p-4">
          <p className="text-sm text-ink-soft">
            {COPY.confirmHint}
          </p>
          <div className="mt-3 flex flex-wrap items-end gap-3">
            <Button type="button" variant="outline" onClick={handleRequestCode} disabled={isSendingCode || !phone}>
              {isSendingCode ? COPY.sending : codeSent ? COPY.resendCode : COPY.getCode}
            </Button>

            {codeSent ? (
              <>
                <div>
                  <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.code}</label>
                  <Input
                    value={code}
                    onChange={(event) => setCode(event.target.value)}
                    placeholder="000000"
                    inputMode="numeric"
                    className="w-32"
                  />
                </div>
                <Button type="button" onClick={handleConfirmCode} disabled={isConfirmingCode || code.length < 6}>
                  {isConfirmingCode ? COPY.checking : COPY.confirm}
                </Button>
              </>
            ) : null}
          </div>
        </div>
      ) : null}

      <div>
        <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.comment}</label>
        <Input value={comment} onChange={(event) => setComment(event.target.value)} placeholder={COPY.commentPlaceholder} />
      </div>

      {error ? (
        <p className="rounded-xl border border-danger/30 bg-danger-tint px-4 py-3 text-sm text-danger">{error}</p>
      ) : null}
      {notice ? (
        <p className="rounded-xl border border-line bg-pine-tint px-4 py-3 text-sm text-pine-strong">{notice}</p>
      ) : null}
      {success ? (
        <p className="rounded-xl border border-pine/30 bg-pine-tint px-4 py-3 text-sm text-pine-strong">{success}</p>
      ) : null}

      <Button type="submit" disabled={isSubmitting || !clinicId || !requestedAt || !phoneConfirmed}>
        {isSubmitting ? COPY.sending : COPY.submit}
      </Button>
      <LegalNote />
    </form>
  )
}
