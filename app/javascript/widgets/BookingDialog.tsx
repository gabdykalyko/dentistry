import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { Button } from '@shared/ui/Button'
import { Input } from '@shared/ui/Input'
import { PhoneInput } from '@shared/ui/PhoneInput'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@shared/ui/Dialog'
import {
  useConfirmPhoneVerificationMutation,
  useCreateAppointmentRequestMutation,
  useRequestPhoneVerificationMutation,
} from '@shared/api/hooks'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { track } from '@shared/lib/track'
import { pickCopy, intlLocale, channelName, channelVia } from '@shared/lib/i18n/copy'

// A slot the patient clicked, read off the link the server rendered.
interface Slot {
  at: string
  dentistId: string
  dentistName: string
  clinicId: string
  clinicName: string
  price: string
}

interface BookingDialogProps {
  signedIn?: boolean
  patientName?: string
  patientPhone?: string
}

const COPY = {
  ru: {
    title: 'Записаться на приём',
    when: 'Когда',
    where: 'Где',
    price: 'Приём',
    name: 'Ваше имя',
    namePlaceholder: 'Как к вам обращаться',
    phone: 'Телефон',
    phoneHint: `Код подтверждения придёт ${channelVia('ru')}`,
    code: `Код из ${channelName()}`,
    getCode: 'Получить код',
    sending: 'Отправляем…',
    confirm: 'Записаться',
    booking: 'Записываем…',
    changePhone: 'Изменить номер',
    doneTitle: 'Вы записаны',
    doneBody: 'Клиника свяжется с вами по указанному телефону.',
    myVisits: 'Мои записи',
    close: 'Закрыть',
    failedCode: 'Не удалось отправить код',
    failedBooking: 'Не удалось записаться на приём',
  },
  kk: {
    title: 'Қабылдауға жазылу',
    when: 'Қашан',
    where: 'Қайда',
    price: 'Қабылдау',
    name: 'Атыңыз',
    namePlaceholder: 'Сізге қалай жүгінейік',
    phone: 'Телефон',
    phoneHint: `Растау коды осы нөмірге ${channelVia('kk')} келеді`,
    code: `${channelName()} коды`,
    getCode: 'Кодты алу',
    sending: 'Жіберілуде…',
    confirm: 'Жазылу',
    booking: 'Жазылуда…',
    changePhone: 'Нөмірді өзгерту',
    doneTitle: 'Сіз жазылдыңыз',
    doneBody: 'Клиника көрсетілген телефон арқылы хабарласады.',
    myVisits: 'Менің жазбаларым',
    close: 'Жабу',
    failedCode: 'Кодты жіберу мүмкін болмады',
    failedBooking: 'Жазылу мүмкін болмады',
  },
}

const readSlot = (link: HTMLElement): Slot | null => {
  const { slotAt, slotDentistId, slotDentistName, slotClinicId, slotClinicName, slotPrice } = link.dataset
  if (!slotAt || !slotDentistId || !slotClinicId) return null

  return {
    at: slotAt,
    dentistId: slotDentistId,
    dentistName: slotDentistName ?? '',
    clinicId: slotClinicId,
    clinicName: slotClinicName ?? '',
    price: slotPrice ?? '',
  }
}

// The whole point of this dialog is that it is the last step, not the first:
// the dentist, the clinic and the time are already decided by the click that
// opened it. All that is left is who is coming.
export const BookingDialog: React.FC<BookingDialogProps> = ({
  signedIn = false,
  patientName = '',
  patientPhone = '',
}) => {
  const copy = pickCopy(COPY)
  // One prefix per mounted dialog, so a label points at its own input.
  const field = React.useId()
  const [slot, setSlot] = React.useState<Slot | null>(null)
  const [step, setStep] = React.useState<'details' | 'code' | 'done'>('details')
  const [name, setName] = React.useState(patientName)
  const [phone, setPhone] = React.useState(patientPhone)
  const [code, setCode] = React.useState('')
  const [error, setError] = React.useState<string | null>(null)

  const [requestCode, { isLoading: isSending }] = useRequestPhoneVerificationMutation()
  const [confirmCode, { isLoading: isConfirming }] = useConfirmPhoneVerificationMutation()
  const [createAppointment, { isLoading: isBooking }] = useCreateAppointmentRequestMutation()

  // The slot links are plain anchors to the dentist's profile, so this page
  // works without JavaScript. Here we take the click instead and keep the
  // patient where they are.
  React.useEffect(() => {
    const onClick = (event: MouseEvent) => {
      if (event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey) return

      const link = (event.target as HTMLElement | null)?.closest<HTMLElement>('[data-slot-at]')
      if (!link) return

      const picked = readSlot(link)
      if (!picked) return

      event.preventDefault()
      track('slot_opened')
      setSlot(picked)
      setStep('details')
      setCode('')
      setError(null)
    }

    document.addEventListener('click', onClick)
    return () => document.removeEventListener('click', onClick)
  }, [])

  const close = () => setSlot(null)

  const book = async () => {
    const result = await createAppointment({
      input: {
        dentistProfileId: slot!.dentistId,
        clinicId: slot!.clinicId,
        requestedAt: slot!.at,
        patientName: signedIn ? undefined : name.trim() || undefined,
        patientPhone: signedIn ? undefined : phone || undefined,
      },
    }).unwrap()

    const errors = result.createAppointmentRequest?.errors ?? []
    if (errors.length) {
      setError(getMutationErrorMessages(errors))
      return
    }

    setStep('done')
  }

  const handleDetails = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)

    try {
      // A signed-in patient has already proved this phone once; a guest has not.
      if (signedIn) return await book()

      const result = await requestCode({ input: { phone } }).unwrap()
      const errors = result.requestPhoneVerification?.errors ?? []
      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      setStep('code')
    } catch {
      setError(copy.failedCode)
    }
  }

  const handleCode = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)

    try {
      const confirmed = await confirmCode({ input: { phone, code } }).unwrap()
      const errors = confirmed.confirmPhoneVerification?.errors ?? []
      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      await book()
    } catch {
      setError(copy.failedBooking)
    }
  }

  const when = slot
    ? new Date(slot.at).toLocaleString(intlLocale(), {
        day: 'numeric',
        month: 'long',
        hour: '2-digit',
        minute: '2-digit',
      })
    : ''

  return (
    <Dialog open={slot !== null} onOpenChange={(open) => !open && close()}>
      <DialogContent className="sm:max-w-md">
        {slot && (
          <>
            <DialogHeader>
              <DialogTitle>{step === 'done' ? copy.doneTitle : copy.title}</DialogTitle>
              <DialogDescription>{slot.dentistName}</DialogDescription>
            </DialogHeader>

            <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-2 rounded-lg bg-secondary p-4 text-sm">
              <dt className="text-muted-foreground">{copy.when}</dt>
              <dd className="font-medium">{when}</dd>
              <dt className="text-muted-foreground">{copy.where}</dt>
              <dd className="font-medium">{slot.clinicName}</dd>
              {slot.price && (
                <>
                  <dt className="text-muted-foreground">{copy.price}</dt>
                  <dd className="font-medium">{Number(slot.price).toLocaleString(intlLocale())} ₸</dd>
                </>
              )}
            </dl>

            {error && <div className="rounded-md bg-danger-tint p-3 text-sm text-danger">{error}</div>}

            {step === 'done' && (
              <div className="space-y-4">
                <p className="text-sm text-muted-foreground">{copy.doneBody}</p>
                <div className="flex gap-3">
                  <a
                    href="/visits"
                    className="flex-1 rounded-md bg-primary px-4 py-2.5 text-center text-sm font-medium text-primary-foreground"
                  >
                    {copy.myVisits}
                  </a>
                  <Button type="button" variant="ghost" onClick={close}>
                    {copy.close}
                  </Button>
                </div>
              </div>
            )}

            {step === 'details' && (
              <form onSubmit={handleDetails} className="space-y-4">
                {!signedIn && (
                  <>
                    <div className="space-y-2">
                      <label className="text-sm font-medium" htmlFor={`${field}-name`}>{copy.name}</label>
                      <Input
                        id={`${field}-name`}
                        value={name}
                        onChange={(e) => setName(e.target.value)}
                        placeholder={copy.namePlaceholder}
                        autoComplete="name"
                        required
                      />
                    </div>

                    <div className="space-y-2">
                      <label className="text-sm font-medium" htmlFor={`${field}-phone`}>{copy.phone}</label>
                      <PhoneInput id={`${field}-phone`} value={phone} onChange={setPhone} autoComplete="tel" required />
                      <p className="text-xs text-muted-foreground">{copy.phoneHint}</p>
                    </div>
                  </>
                )}

                <Button type="submit" className="w-full" disabled={isSending || isBooking}>
                  {isSending || isBooking
                    ? copy.sending
                    : signedIn
                      ? copy.confirm
                      : copy.getCode}
                </Button>
                <LegalNote />
              </form>
            )}

            {step === 'code' && (
              <form onSubmit={handleCode} className="space-y-4">
                <div className="space-y-2">
                  <label className="text-sm font-medium" htmlFor={`${field}-code`}>{copy.code}</label>
                  <Input
                    id={`${field}-code`}
                    inputMode="numeric"
                    value={code}
                    onChange={(e) => setCode(e.target.value)}
                    placeholder="123456"
                    autoComplete="one-time-code"
                    required
                  />
                </div>

                <Button type="submit" className="w-full" disabled={isConfirming || isBooking}>
                  {isConfirming || isBooking ? copy.booking : copy.confirm}
                </Button>

                <button
                  type="button"
                  onClick={() => setStep('details')}
                  className="w-full text-sm text-muted-foreground hover:underline"
                >
                  {copy.changePhone}
                </button>
              </form>
            )}
          </>
        )}
      </DialogContent>
    </Dialog>
  )
}
