import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { useCreateAppointmentRequestMutation, useGetAvailableSlotsQuery } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'
import { BookingDone, WhatsappLink } from '@widgets/BookingDone'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { pickCopy, intlLocale } from '@shared/lib/i18n/copy'

interface Clinic {
  id: string
  name: string
  city: string
  // wa.me link with the message typed, when the dentist or clinic has a number.
  whatsappUrl?: string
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
}

// Free days shown before "Ещё даты".
const DAYS_SHOWN = 6

const formatDay = (date: string): string =>
  new Date(date).toLocaleDateString(intlLocale(), { weekday: 'short', day: 'numeric', month: 'short' })

const formatTime = (time: string): string =>
  new Date(time).toLocaleTimeString(intlLocale(), { hour: '2-digit', minute: '2-digit' })

const pad = (value: number) => String(value).padStart(2, '0')

const isoDay = (date: Date): string => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`

const buildDefaultRequestedAt = (): string => {
  const date = new Date()
  date.setDate(date.getDate() + 1)

  return `${isoDay(date)}T10:00`
}

// A clinic without a published schedule still takes a wished-for time. The
// browser's own date-time field printed "14-Dec-2026" in English in the middle
// of a Russian page, so the form offers its own: the next two weeks as day
// chips in the page's language, and the half hours of a working day.
const FREE_FORM_DAYS = 14
const FREE_FORM_TIMES = Array.from({ length: 23 }, (_, index) => {
  const minutes = 9 * 60 + index * 30
  return `${pad(Math.floor(minutes / 60))}:${pad(minutes % 60)}`
})

const freeFormDays = (): string[] =>
  Array.from({ length: FREE_FORM_DAYS }, (_, index) => {
    const date = new Date()
    date.setDate(date.getDate() + index + 1)
    return isoDay(date)
  })

const formatPlainDay = (day: string): string => {
  const [year, month, date] = day.split('-').map(Number)
  return new Date(year, month - 1, date).toLocaleDateString(intlLocale(), {
    weekday: 'short',
    day: 'numeric',
    month: 'short',
  })
}

const COPY = pickCopy({
  ru: {
    noClinics: 'У врача пока нет активных клиник, поэтому заявку отправить нельзя.',
    signInHint: 'Чтобы записаться, войдите через Telegram: туда же придёт ответ клиники.',
    clinic: 'Клиника',
    sending: 'Отправка…',
    when: 'Когда',
    moreDays: 'Ещё даты',
    desiredTime: 'Желаемое время',
    desiredDay: 'День',
    desiredHour: 'Время',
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
    sending: 'Жіберілуде…',
    when: 'Қашан',
    moreDays: 'Басқа күндер',
    desiredTime: 'Қалаған уақыт',
    desiredDay: 'Күн',
    desiredHour: 'Уақыт',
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
export const BookingForm: React.FC<BookingFormProps> = ({ dentistProfileId, clinics, signedIn: signedInOnLoad }) => {
  const [signedIn, setSignedIn] = React.useState(signedInOnLoad)
  const [clinicId, setClinicId] = React.useState(clinics[0]?.id ?? '')
  const [requestedAt, setRequestedAt] = React.useState(buildDefaultRequestedAt)
  const [selectedDate, setSelectedDate] = React.useState('')
  // The first week of free days, the rest a click away: fourteen date chips
  // pushed the times and the contacts off the screen.
  const [allDays, setAllDays] = React.useState(false)
  const [comment, setComment] = React.useState('')
  const [error, setError] = React.useState<string | null>(null)
  const [sent, setSent] = React.useState<Sent | null>(null)
  const clinic = clinics.find((candidate) => candidate.id === clinicId)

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

  const [createAppointment, { isLoading: isSubmitting }] = useCreateAppointmentRequestMutation()

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)

    try {
      const result = await createAppointment({
        input: {
          dentistProfileId,
          clinicId,
          requestedAt: new Date(requestedAt).toISOString(),
          comment: comment || undefined,
        },
      }).unwrap()

      const errors = result.createAppointmentRequest?.errors ?? []
      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      const appointment = result.createAppointmentRequest?.appointment
      setComment('')
      setSent({
        dentistName: appointment?.dentistProfile.fullName ?? '',
        clinicName: appointment?.clinic.name ?? clinic?.name ?? '',
        at: appointment?.requestedAt ?? new Date(requestedAt).toISOString(),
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
          <p className="mb-2 block text-sm font-medium text-ink-soft">{COPY.desiredTime}</p>
          <div className="flex flex-wrap gap-2" role="group" aria-label={COPY.desiredDay}>
            {(allDays ? freeFormDays() : freeFormDays().slice(0, DAYS_SHOWN)).map((day) => (
              <button
                key={day}
                type="button"
                aria-pressed={requestedAt.startsWith(day)}
                onClick={() => setRequestedAt(`${day}T${requestedAt.slice(11, 16) || '10:00'}`)}
                className={`rounded-xl border px-3 py-2 text-sm transition ${
                  requestedAt.startsWith(day)
                    ? 'border-line-strong bg-pine-tint text-pine-strong'
                    : 'border-line text-ink-soft hover:bg-sand'
                }`}
              >
                {formatPlainDay(day)}
              </button>
            ))}
            {!allDays ? (
              <button
                type="button"
                onClick={() => setAllDays(true)}
                className="rounded-xl px-3 py-2 text-sm font-medium text-pine transition hover:text-pine-strong"
              >
                {COPY.moreDays}
              </button>
            ) : null}
          </div>
          <label className="mt-3 block text-sm text-ink-soft">
            <span className="sr-only">{COPY.desiredHour}</span>
            <select
              value={requestedAt.slice(11, 16)}
              onChange={(event) => setRequestedAt(`${requestedAt.slice(0, 10)}T${event.target.value}`)}
              className="h-10 rounded-xl border border-line bg-surface px-3 text-sm text-ink"
            >
              {FREE_FORM_TIMES.map((time) => (
                <option key={time} value={time}>{time}</option>
              ))}
            </select>
          </label>
          <p className="mt-2 text-sm text-ink-faint">
            {isLoadingSlots
              ? COPY.loadingSlots
              : COPY.noSchedule}
          </p>
        </div>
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
      <Button type="submit" disabled={isSubmitting || !clinicId || !requestedAt || !signedIn}>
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
