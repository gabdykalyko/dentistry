import React from 'react'
import {
  useConfirmPhoneVerificationMutation,
  useCreateAppointmentRequestMutation,
  useRequestPhoneVerificationMutation,
} from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { PhoneInput } from '@shared/ui/PhoneInput'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

interface Clinic {
  id: string
  name: string
  city: string
}

interface BookingFormProps {
  dentistProfileId: string
  clinics: Clinic[]
  signedIn: boolean
  patientName?: string
  patientPhone?: string
}

const buildDefaultRequestedAt = (): string => {
  const date = new Date()
  date.setDate(date.getDate() + 1)
  date.setHours(10, 0, 0, 0)

  const pad = (value: number) => String(value).padStart(2, '0')

  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`
}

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
  const [comment, setComment] = React.useState('')
  const [name, setName] = React.useState(patientName)
  const [phone, setPhone] = React.useState(patientPhone)
  const [code, setCode] = React.useState('')
  const [codeSent, setCodeSent] = React.useState(false)
  const [phoneConfirmed, setPhoneConfirmed] = React.useState(signedIn)
  const [error, setError] = React.useState<string | null>(null)
  const [notice, setNotice] = React.useState<string | null>(null)
  const [success, setSuccess] = React.useState<string | null>(null)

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
      setNotice('Код отправлен. Введите его ниже.')
    } catch {
      setError('Не удалось отправить код.')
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
      setNotice('Телефон подтверждён.')
    } catch {
      setError('Не удалось подтвердить код.')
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
        ? 'Заявка отправлена. Следите за ней в личном кабинете.'
        : 'Заявка отправлена. Клиника свяжется с вами по указанному телефону.')
    } catch {
      setError('Не удалось отправить заявку на приём.')
    }
  }

  if (!clinics.length) {
    return (
      <p className="text-sm text-gray-500">
        У врача пока нет активных клиник, поэтому заявку отправить нельзя.
      </p>
    )
  }

  return (
    <form className="space-y-4" onSubmit={handleSubmit}>
      {!signedIn ? (
        <p className="rounded-xl border border-sky-100 bg-sky-50 px-4 py-3 text-sm text-sky-800">
          Можно отправить заявку без входа в аккаунт: подтвердите телефон кодом,
          и клиника свяжется с вами.
        </p>
      ) : null}

      <div>
        <label className="mb-2 block text-sm font-medium text-gray-700">Клиника</label>
        <select
          value={clinicId}
          onChange={(event) => setClinicId(event.target.value)}
          className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
        >
          {clinics.map((clinic) => (
            <option key={clinic.id} value={clinic.id}>
              {clinic.name} · {clinic.city}
            </option>
          ))}
        </select>
      </div>

      {!signedIn ? (
        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label className="mb-2 block text-sm font-medium text-gray-700">Как к вам обращаться</label>
            <Input value={name} onChange={(event) => setName(event.target.value)} placeholder="Имя пациента" />
          </div>
          <div>
            <label className="mb-2 block text-sm font-medium text-gray-700">Телефон</label>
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
        <div className="rounded-xl border border-slate-200 p-4">
          <p className="text-sm text-slate-600">
            Телефон нужно подтвердить: мы отправим на него одноразовый код.
          </p>
          <div className="mt-3 flex flex-wrap items-end gap-3">
            <Button type="button" variant="outline" onClick={handleRequestCode} disabled={isSendingCode || !phone}>
              {isSendingCode ? 'Отправка...' : codeSent ? 'Отправить код снова' : 'Получить код'}
            </Button>

            {codeSent ? (
              <>
                <div>
                  <label className="mb-2 block text-sm font-medium text-gray-700">Код из сообщения</label>
                  <Input
                    value={code}
                    onChange={(event) => setCode(event.target.value)}
                    placeholder="000000"
                    inputMode="numeric"
                    className="w-32"
                  />
                </div>
                <Button type="button" onClick={handleConfirmCode} disabled={isConfirmingCode || code.length < 6}>
                  {isConfirmingCode ? 'Проверка...' : 'Подтвердить'}
                </Button>
              </>
            ) : null}
          </div>
        </div>
      ) : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <div>
          <label className="mb-2 block text-sm font-medium text-gray-700">Желаемое время</label>
          <input
            type="datetime-local"
            value={requestedAt}
            onChange={(event) => setRequestedAt(event.target.value)}
            className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
          />
        </div>
        <div>
          <label className="mb-2 block text-sm font-medium text-gray-700">Комментарий</label>
          <Input value={comment} onChange={(event) => setComment(event.target.value)} placeholder="Что беспокоит" />
        </div>
      </div>

      {error ? (
        <p className="rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{error}</p>
      ) : null}
      {notice ? (
        <p className="rounded-xl border border-sky-200 bg-sky-50 px-4 py-3 text-sm text-sky-800">{notice}</p>
      ) : null}
      {success ? (
        <p className="rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-700">{success}</p>
      ) : null}

      <Button type="submit" disabled={isSubmitting || !clinicId || !requestedAt || !phoneConfirmed}>
        {isSubmitting ? 'Отправка...' : 'Отправить заявку'}
      </Button>
    </form>
  )
}
