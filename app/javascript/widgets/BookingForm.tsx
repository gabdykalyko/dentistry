import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { useCreateAppointmentRequestMutation, useGetAvailableSlotsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'
import { BookingDone, WhatsappLink } from '@widgets/BookingDone'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, intlLocale } from '@shared/lib/i18n/copy'
import { formatDay, formatTime } from '@shared/lib/datetime'

interface Clinic {
  id: string
  name: string
  city: string
  // wa.me link with the message typed, when the dentist or clinic has a number.
  whatsappUrl?: string
  // Only where no hours are published: the wished-for times that would be
  // accepted (no day off, nothing already taken).
  freeTimes?: { date: string; times: string[] }[]
}

interface Sent {
  dentistName: string
  clinicName: string
  at: string
}

interface BookingFormProps {
  dentistProfileId: string
  clinics: Clinic[]
  signedIn: boolean
  // From a procedure's page: the visit is booked for it, at its length.
  service?: { id: string; title: string }
}

// Free days shown before "Ещё даты".
const DAYS_SHOWN = 6

const COPY = pickCopy({
  ru: {
    noClinics: 'У врача пока нет активных клиник, поэтому заявку отправить нельзя.',
    signInHint: 'Чтобы записаться, войдите через Telegram: туда же придёт ответ клиники.',
    clinic: 'Клиника',
    service: 'Процедура',
    sending: 'Отправка…',
    when: 'Когда',
    moreDays: 'Ещё даты',
    desiredTime: 'Желаемое время',
    noTimes: 'Свободного времени в этой клинике сейчас нет.',
    loadingSlots: 'Проверяем свободное время…',
    noSchedule: 'Клиника не публикует расписание, поэтому укажите удобное время — она подтвердит или предложит другое.',
    comment: 'Комментарий',
    commentPlaceholder: 'Что беспокоит',
    submit: 'Отправить заявку',
    failedSubmit: 'Не удалось отправить заявку на приём.',
    orWrite: 'Удобнее переписываться? Клиника ответит в WhatsApp.',
    again: 'Ещё одна заявка',
  },
  kk: {
    noClinics: 'Дәрігердің белсенді клиникалары әзірге жоқ, сондықтан өтінім жіберу мүмкін емес.',
    signInHint: 'Жазылу үшін Telegram арқылы кіріңіз: клиниканың жауабы да сонда келеді.',
    clinic: 'Клиника',
    service: 'Ем-шара',
    sending: 'Жіберілуде…',
    when: 'Қашан',
    moreDays: 'Басқа күндер',
    desiredTime: 'Қалаған уақыт',
    noTimes: 'Бұл клиникада қазір бос уақыт жоқ.',
    loadingSlots: 'Бос уақыт тексерілуде…',
    noSchedule: 'Клиника кестесін жарияламайды, сондықтан ыңғайлы уақытты көрсетіңіз — ол растайды немесе басқасын ұсынады.',
    comment: 'Пікір',
    commentPlaceholder: 'Не мазалайды',
    submit: 'Өтінім жіберу',
    failedSubmit: 'Қабылдауға өтінім жіберу мүмкін болмады.',
    orWrite: 'Хат жазысқан ыңғайлы ма? Клиника WhatsApp-та жауап береді.',
    again: 'Тағы бір өтінім',
  },
})

// The only genuinely interactive part of a dentist profile. Booking needs an
// account (beta: Telegram sign-in), which the form asks for in place, without
// losing the time already picked.
export const BookingForm: React.FC<BookingFormProps> = ({ dentistProfileId, clinics, signedIn: signedInOnLoad, service }) => {
  const [signedIn, setSignedIn] = React.useState(signedInOnLoad)
  const [clinicId, setClinicId] = React.useState(clinics[0]?.id ?? '')
  // null: not chosen yet; '': the chosen one was refused, the patient picks again.
  const [requestedAt, setRequestedAt] = React.useState<string | null>(null)
  // Refused wished-for times: the page's list does not reload, so they are
  // taken off it here.
  const [refused, setRefused] = React.useState<string[]>([])
  const [selectedDate, setSelectedDate] = React.useState('')
  // The first week of free days, the rest a click away: fourteen date chips
  // pushed the times and the contacts off the screen.
  const [allDays, setAllDays] = React.useState(false)
  const [comment, setComment] = React.useState('')
  const [error, setError] = React.useState<string | null>(null)
  const [sent, setSent] = React.useState<Sent | null>(null)
  const clinic = clinics.find((candidate) => candidate.id === clinicId)

  // Free times for this dentist at the chosen clinic: slots from its hours, or,
  // where none are published, the wished-for times the page came with.
  const freeForm = Boolean(clinic?.freeTimes)
  const { data: slotsData, isFetching: isLoadingSlots, refetch } = useGetAvailableSlotsQuery(
    { dentistProfileId, clinicId, serviceId: service?.id },
    { skip: !clinicId || freeForm }
  )
  const days = clinic?.freeTimes
    ? clinic.freeTimes
        .map((day) => ({ date: day.date, times: day.times.filter((time) => !refused.includes(time)) }))
        .filter((day) => day.times.length > 0)
    : (slotsData?.availableSlots ?? [])
  const activeDay = days.find((day) => day.date === selectedDate) ?? days[0]

  React.useEffect(() => {
    if (!activeDay || selectedDate === activeDay.date) return
    setSelectedDate(activeDay.date)
  }, [activeDay, selectedDate])

  // The first free time is offered until the patient chooses. After a time was
  // refused (somebody took it) nothing is chosen for them: they pick again.
  React.useEffect(() => {
    if (requestedAt === '') return
    const first = activeDay?.times[0]
    if (first && !activeDay?.times.includes(requestedAt ?? '')) setRequestedAt(first)
  }, [activeDay, requestedAt])

  const [createAppointment, { isLoading: isSubmitting }] = useCreateAppointmentRequestMutation()

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)
    if (!requestedAt) return

    try {
      const result = await createAppointment({
        input: {
          dentistProfileId,
          clinicId,
          requestedAt,
          comment: comment || undefined,
          serviceId: service?.id,
        },
      }).unwrap()

      const errors = result.createAppointmentRequest?.errors ?? []
      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        if (errors.some((failure) => failure.code === 'SLOT_UNAVAILABLE')) {
          setRequestedAt('')
          if (freeForm) setRefused((times) => [...times, requestedAt])
          else void refetch()
        }
        return
      }

      const appointment = result.createAppointmentRequest?.appointment
      setComment('')
      setSent({
        dentistName: appointment?.dentistProfile.fullName ?? '',
        clinicName: appointment?.clinic.name ?? clinic?.name ?? '',
        at: appointment?.requestedAt ?? requestedAt,
      })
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

  if (sent) {
    return <BookingDone {...sent} whatsappUrl={clinic?.whatsappUrl} onAgain={() => setSent(null)} againLabel={COPY.again} />
  }

  return (
    <form className="space-y-4" onSubmit={handleSubmit}>
      {service ? (
        <p className="text-sm text-ink-soft">
          {COPY.service}: <span className="font-semibold text-ink">{service.title}</span>
        </p>
      ) : null}
      {clinics.length > 1 ? (
        <div>
          <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.clinic}</label>
          <select
            value={clinicId}
            onChange={(event) => setClinicId(event.target.value)}
            className="w-full rounded-xl border border-line bg-surface px-3 py-2 text-sm"
          >
            {clinics.map((clinic) => (
              <option key={clinic.id} value={clinic.id}>
                {clinic.name} · {clinic.city}
              </option>
            ))}
          </select>
        </div>
      ) : null}

      {days.length > 0 ? (
        <div>
          <label className="mb-2 block text-sm font-medium text-ink-soft">{freeForm ? COPY.desiredTime : COPY.when}</label>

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
                {formatDay(day.date, intlLocale())}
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
                {formatTime(time, intlLocale())}
              </button>
            ))}
          </div>
          {freeForm ? <p className="mt-2 text-sm text-ink-faint">{COPY.noSchedule}</p> : null}
        </div>
      ) : (
        <p className="text-sm text-ink-faint">{isLoadingSlots ? COPY.loadingSlots : COPY.noTimes}</p>
      )}

      {/* Time first, as on a listing card; signing in, if needed, after. */}
      {!signedIn ? (
        <div className="space-y-3 rounded-xl border border-line p-4">
          <p className="text-sm text-ink-soft">{COPY.signInHint}</p>
          <TelegramLoginButton onSignedIn={() => setSignedIn(true)} />
        </div>
      ) : null}

      <div>
        <label className="mb-2 block text-sm font-medium text-ink-soft">{COPY.comment}</label>
        <Input value={comment} onChange={(event) => setComment(event.target.value)} placeholder={COPY.commentPlaceholder} />
      </div>

      {error ? (
        <p className="rounded-xl border border-danger/30 bg-danger-tint px-4 py-3 text-sm text-danger">{error}</p>
      ) : null}
      <Button type="submit" disabled={isSubmitting || !clinicId || days.length === 0 || !requestedAt || !signedIn}>
        {isSubmitting ? COPY.sending : COPY.submit}
      </Button>
      <LegalNote />

      {/* The other way in, for people who would rather write than pick a time.
          Booking itself stays a request through the site. */}
      {clinic?.whatsappUrl ? (
        <div className="border-t border-line pt-4">
          <p className="mb-2 text-sm text-ink-soft">{COPY.orWrite}</p>
          <WhatsappLink url={clinic.whatsappUrl} />
        </div>
      ) : null}
    </form>
  )
}
